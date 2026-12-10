// Keeps the counts on the side menu's destinations current -- one mechanism
// for every badge (today: Requests, Visitors and Phone).
//
// WHY THIS EXISTS
//
// The shell watches every destination's badge on every build (it needs them
// for the menu button's dot), so a badge's provider stays alive for the whole
// session and is read once. The screens behind those destinations re-read
// their own counts on their 45 s polls, but only while they are on screen --
// so without this a member's new request never lights the menu until the desk
// happens to open Requests, which defeats the badge.
//
// The ruling (2026-12-10): badge counts refresh
//   (a) when the side menu opens -- `StaffShell` calls [refreshStaffBadges]
//       from `Scaffold.onDrawerChanged`;
//   (b) when the app comes back to the foreground (`AppLifecycleState.resumed`);
//   (c) on a slow poll, every [staffBadgeRefreshIntervalProvider] (2 min),
//       while the app is in the foreground and signed in -- [StaffBadgeRefresher]
//       lives inside the signed-in shell, so it exists only while someone is.
// The screens' own 45 s polls are separate and unchanged.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff/staff_permissions.dart';
import 'package:logfitness_flutter/features/visitors/visitor_list_controller.dart';

/// How often the badge counts are re-read while the app is in the foreground.
/// A provider so a test can shrink it.
final staffBadgeRefreshIntervalProvider = Provider<Duration>(
  (ref) => const Duration(minutes: 2),
);

/// Re-reads every badge count the side menu shows. Add a destination's count
/// provider here when it gains a badge.
void refreshStaffBadges(WidgetRef ref) {
  ref.invalidate(requestsBadgeCountProvider);
  ref.invalidate(newAppBookingsCountProvider);
  // Reads nothing for a role without Phone: nobody is watching the count.
  ref.invalidate(phoneUnreadProvider);
  _rereadFailedChrome(ref);
}

/// The shell reads these once and shows nothing when they fail -- branch names
/// (and an owner's branch list), the signed-in person's name, the check-out
/// switch. Riverpod only retries them briefly, so a failed one is asked again
/// here. One that loaded, or that nothing has asked for, is left alone.
void _rereadFailedChrome(WidgetRef ref) {
  if (ref.exists(branchesProvider) && ref.read(branchesProvider).hasError) {
    ref.invalidate(branchesProvider);
  }
  if (ref.exists(staffDisplayProvider) &&
      ref.read(staffDisplayProvider).hasError) {
    ref.invalidate(staffDisplayProvider);
  }
  if (ref.exists(trackCheckOutProvider) &&
      ref.read(trackCheckOutProvider).hasError) {
    ref.invalidate(trackCheckOutProvider);
  }
}

/// The Visitors destination's badge: app bookings nobody has acted on yet.
int? visitorsBadge(WidgetRef ref) =>
    ref.watch(newAppBookingsCountProvider).value;

/// Wraps the signed-in shell's body and runs triggers (b) and (c).
class StaffBadgeRefresher extends ConsumerStatefulWidget {
  const StaffBadgeRefresher({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<StaffBadgeRefresher> createState() =>
      StaffBadgeRefresherState();
}

@visibleForTesting
class StaffBadgeRefresherState extends ConsumerState<StaffBadgeRefresher> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  /// Whether the slow poll is running. For tests.
  bool get isPolling => _timer != null;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (AppLifecycleState state) {
        if (!mounted) return;
        if (state == AppLifecycleState.resumed) {
          // Permissions are re-read on every return to the foreground (Task
          // 3.5): a role edited on the console while the phone slept.
          refreshStaffPermissions(ref);
          if (_timer == null) {
            refreshStaffBadges(ref);
            _start();
          }
        } else if (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached) {
          _stop();
        }
      },
    );
    _start();
  }

  void _start() {
    _timer ??= Timer.periodic(ref.read(staffBadgeRefreshIntervalProvider), (_) {
      if (mounted) refreshStaffBadges(ref);
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
