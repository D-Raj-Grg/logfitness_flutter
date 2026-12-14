// The Requests destination: what members asked the gym for from outside the
// counter -- a renewal from the card balance page, a new app PIN from the
// LOG Fitness app's "Forgot your PIN?". Two tabs, Renewals and PIN resets: the
// two sections of the console's `/members/requests` ("Member requests").
//
// THE POLL
//
// There is no realtime in this app (global constraints), so the list is
// re-read when the destination comes on screen, on pull-to-refresh, and every
// [requestsPollIntervalProvider] (45 s, the console's fallback interval) while
// two things are both true: this destination is the one on screen
// (`activeStaffDestinationProvider` -- the shell keeps visited destinations
// mounted, so being built is not being seen) and the app is in the
// foreground. The timer is started and stopped as those change rather than
// left ticking and skipping, and it is cancelled on dispose: a leaked periodic
// timer keeps hitting the database from a screen that is gone.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/requests/pin_reset_requests_tab.dart';
import 'package:logfitness_flutter/features/requests/renewal_requests_tab.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';

/// `StaffDestination.id` of the Requests destination.
const String requestsDestinationId = 'requests';

class RequestsScreen extends ConsumerStatefulWidget {
  const RequestsScreen({super.key});

  @override
  ConsumerState<RequestsScreen> createState() => RequestsScreenState();
}

/// Public only so a test can read [isPolling].
@visibleForTesting
class RequestsScreenState extends ConsumerState<RequestsScreen> {
  Timer? _timer;
  bool _foreground = true;
  late final AppLifecycleListener _lifecycle;
  late final ProviderSubscription<String> _active;

  bool get _onScreen =>
      ref.read(activeStaffDestinationProvider) == requestsDestinationId;

  @override
  void initState() {
    super.initState();
    // `AppLifecycleListener`, not `WidgetsBindingObserver`, as
    // `notification_log_screen.dart` explains.
    _lifecycle = AppLifecycleListener(
      onStateChange: (AppLifecycleState state) {
        if (!mounted) return;
        final bool foreground = state == AppLifecycleState.resumed;
        if (foreground == _foreground) return;
        _foreground = foreground;
        // Back from the background: what was missed is read at once rather
        // than up to 45 s later.
        if (foreground && _onScreen) refreshMemberRequests(ref);
        _syncTimer();
      },
    );
    _active = ref.listenManual<String>(activeStaffDestinationProvider, (
      String? previous,
      String next,
    ) {
      // Coming back to this destination is "opening" it: read it fresh.
      if (next == requestsDestinationId && previous != requestsDestinationId) {
        refreshMemberRequests(ref);
      }
      _syncTimer();
    });
    _syncTimer();
  }

  void _syncTimer() {
    final bool shouldPoll = _onScreen && _foreground;
    if (shouldPoll && _timer == null) {
      _timer = Timer.periodic(ref.read(requestsPollIntervalProvider), (_) {
        if (!mounted || !_onScreen || !_foreground) return;
        refreshMemberRequests(ref);
      });
    } else if (!shouldPoll) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _active.close();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Whether the poll timer is running. For tests.
  @visibleForTesting
  bool get isPolling => _timer != null;

  @override
  Widget build(BuildContext context) {
    // Both tabs read their lists as soon as the screen opens (the poll
    // refreshes both), so the count on each tab is known before it is tapped.
    final int? renewals = ref
        .watch(pendingRenewalRequestsProvider)
        .value
        ?.length;
    final int? pins = ref.watch(pendingPinResetRequestsProvider).value?.length;
    String label(String name, int? count) =>
        count == null || count == 0 ? name : '$name ($count)';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Column(
          children: <Widget>[
            TabBar(
              tabs: <Widget>[
                Tab(
                  key: const ValueKey<String>('requests-tab-renewals'),
                  text: label('Renewals', renewals),
                ),
                Tab(
                  key: const ValueKey<String>('requests-tab-pins'),
                  text: label('PIN resets', pins),
                ),
              ],
            ),
            const Expanded(
              child: TabBarView(
                children: <Widget>[RenewalRequestsTab(), PinResetRequestsTab()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
