// The check-in console.
//
// The counter's busiest screen, so it is built around one thing: type a phone
// number, see who it is and what is true about them, check them in. The status
// banner is the point, not decoration — the database records the visit either
// way, and telling the desk that this member expired last week is the entire
// value the software adds at the door.
//
// With the search box empty it lists today's check-ins, door taps included
// (`today_check_ins.dart`). There is no realtime, so that list is re-read when
// the destination comes on screen, on pull-to-refresh, after a check-in made
// here, and every [checkInPollIntervalProvider] while this screen is the one
// being looked at.
//
// It is the "Today" tab of the Check-in destination
// (`check_in_destination.dart`), beside the history.
//
// A widget that builds a PostgREST query is a review failure (PLANNING.md §6).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/attendance/attendance_rpc_results.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/attendance/attendance_log_controller.dart';
import 'package:logfitness_flutter/features/attendance/check_in_controller.dart';
import 'package:logfitness_flutter/features/attendance/in_gym_controller.dart';
import 'package:logfitness_flutter/features/attendance/scan_check_in_screen.dart';
import 'package:logfitness_flutter/features/attendance/today_check_ins.dart';
import 'package:logfitness_flutter/features/members/widgets/member_avatar.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/list_filter_menu.dart';
import 'package:logfitness_flutter/features/common/list_kit.dart';
import 'package:logfitness_flutter/features/common/motion.dart';
import 'package:logfitness_flutter/features/common/search_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// What the desk is told, in words rather than enum names.
String checkInBannerLabel(CheckInBanner banner) => switch (banner) {
  CheckInBanner.active => 'Membership active',
  CheckInBanner.expiring => 'Expiring soon',
  CheckInBanner.upcoming => 'Membership not started yet',
  // Frozen is not expired, and saying so matters: a frozen member has not
  // lapsed, and telling them they have is a bad conversation to have at a
  // counter.
  CheckInBanner.frozen => 'Membership frozen',
  CheckInBanner.expired => 'Membership expired',
  CheckInBanner.none => 'No membership',
  CheckInBanner.left => 'This member has left',
};

/// `StaffDestination.id` of the Check-in destination.
const String checkInDestinationId = 'check-in';

/// The tabs of the Check-in destination, in the order they are shown.
enum CheckInTab { today, history }

/// Which of them is showing. Held here rather than in the tab strip so this
/// screen can tell whether it is the one being looked at.
class CheckInTabChoice extends Notifier<CheckInTab> {
  @override
  CheckInTab build() => CheckInTab.today;

  void select(CheckInTab tab) => state = tab;
}

final checkInTabProvider =
    NotifierProvider.autoDispose<CheckInTabChoice, CheckInTab>(
      CheckInTabChoice.new,
    );

class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({super.key});

  @override
  ConsumerState<CheckInScreen> createState() => CheckInScreenState();
}

/// Public only so a test can read [isPolling].
@visibleForTesting
class CheckInScreenState extends ConsumerState<CheckInScreen> {
  final TextEditingController _search = TextEditingController();
  CheckInResult? _lastResult;
  final ValueNotifier<bool> _fabExtended = ValueNotifier<bool>(true);

  final SearchDebounce _debounce = SearchDebounce();

  Timer? _timer;
  bool _foreground = true;
  late final AppLifecycleListener _lifecycle;
  late final ProviderSubscription<String> _active;
  late final ProviderSubscription<CheckInTab> _tab;

  bool get _onScreen =>
      ref.read(activeStaffDestinationProvider) == checkInDestinationId &&
      ref.read(checkInTabProvider) == CheckInTab.today;

  /// Whether the poll timer is running. For tests.
  @visibleForTesting
  bool get isPolling => _timer != null;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (AppLifecycleState state) {
        if (!mounted) return;
        final bool foreground = state == AppLifecycleState.resumed;
        if (foreground == _foreground) return;
        _foreground = foreground;
        if (foreground && _onScreen) _refresh();
        _syncTimer();
      },
    );
    // The shell keeps destinations mounted, so being built is not being seen.
    _active = ref.listenManual<String>(activeStaffDestinationProvider, (
      String? previous,
      String next,
    ) {
      if (previous != next && _onScreen) _refresh();
      _syncTimer();
    });
    _tab = ref.listenManual<CheckInTab>(checkInTabProvider, (_, _) {
      if (_onScreen) _refresh();
      _syncTimer();
    });
    _syncTimer();
  }

  void _syncTimer() {
    final bool shouldPoll = _onScreen && _foreground;
    if (shouldPoll && _timer == null) {
      _timer = Timer.periodic(ref.read(checkInPollIntervalProvider), (_) {
        // Not while the scanner or a member's record is on top of this.
        if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
        _refresh();
      });
    } else if (!shouldPoll) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _debounce.cancel();
    _active.close();
    _tab.close();
    _lifecycle.dispose();
    _search.dispose();
    _fabExtended.dispose();
    super.dispose();
  }

  /// Today's log for the branches in view -- the History tab's, for today. The day is
  /// the gym's, and enough rows for a whole one, so a re-read never folds away
  /// pages someone had opened.
  AttendanceLogFilter _todayFilter(BranchScope scope) => AttendanceLogFilter(
    branchIds: scope.effectiveBranchIds,
    on: todayInOrgTimezone(),
    pageSize: 200,
  );

  void _refresh() {
    // Rebuilds so that a screen left open past midnight moves to the new day.
    setState(() {});
    ref.invalidate(
      attendanceLogProvider(_todayFilter(ref.read(branchScopeProvider))),
    );
    ref.invalidate(inGymNowProvider);
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(checkInSearchProvider);
    final busy = ref.watch(checkInControllerProvider);
    // Whether this gym records check-out. Off until the setting is read, and
    // off is what an unset key means: nobody is shown a roster that cannot be
    // trusted, and the screen is today's screen.
    final bool trackCheckOut = ref.watch(trackCheckOutProvider).value ?? false;

    final String typed = _search.text.trim();
    final bool searching = typed.isNotEmpty;
    // A term nobody has asked for yet is already loading: the last term's
    // members are not an answer to this one, and must not be checked in.
    final AsyncValue<List<MemberOverview>> shown =
        typed == ref.read(checkInSearchProvider.notifier).term
        ? results
        : const AsyncValue<List<MemberOverview>>.loading();

    // The History tab's own gate (`checkin.view`). Watched while searching too, so
    // clearing the box returns to a list that is already there.
    final bool canSeeLog = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.viewCheckIns);
    final BranchScope scope = ref.watch(branchScopeProvider);
    final AttendanceLogFilter? today = canSeeLog ? _todayFilter(scope) : null;
    if (today != null) {
      ref.watch(attendanceLogProvider(today));
    }

    return Scaffold(
      floatingActionButton: CollapsingFab(
        // Unique hero tag: the staff shell keeps every destination mounted, so
        // two default-tagged FABs land in one route subtree and Flutter
        // asserts. Not a test artefact — it throws in the running app too.
        heroTag: 'check-in-scan-fab',
        icon: Icons.qr_code_scanner,
        label: 'Scan',
        extended: _fabExtended,
        // The reason to reach for the phone at all. Search stays the fallback
        // for a member whose screen is dead or who never opened the app.
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => const ScanCheckInScreen()),
        ),
      ),
      body: Column(
        children: <Widget>[
          ListSearchRow(
            controller: _search,
            // Phone is the identity anchor (PLANNING.md §5) and what the desk
            // is told at the door.
            hintText: 'Phone, name or member code',
            // Deliberately not autofocused. The shell keeps every destination
            // mounted in an IndexedStack, so an autofocus here fires on mount
            // rather than on arrival: it raised the keypad over whichever
            // screen the shell had actually opened on, and nothing put it away
            // again. The desk taps the field.
            keyboardType: TextInputType.phone,
            // TextField only unfocuses on an outside tap on desktop by
            // default, so on a phone the keypad stayed up over the results it
            // was covering. Taps outside the field now dismiss it.
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            onChanged: (String value) {
              _fabExtended.value = true;
              setState(() {});
              _debounce.run(value, (String term) {
                if (mounted) {
                  ref.read(checkInSearchProvider.notifier).search(term);
                }
              });
            },
            onClear: () {
              _fabExtended.value = true;
              _debounce.cancel();
              ref.read(checkInSearchProvider.notifier).clear();
              setState(() => _lastResult = null);
            },
          ),
          Reveal(
            child: _lastResult == null
                ? null
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Brand.spaceMd,
                      Brand.spaceXs,
                      Brand.spaceMd,
                      Brand.spaceSm,
                    ),
                    child: CheckInOutcomeCard(
                      result: _lastResult,
                      onDismiss: () => setState(() => _lastResult = null),
                    ),
                  ),
          ),
          Expanded(
            child: FabScrollListener(
              extended: _fabExtended,
              child: searching
                  ? AsyncListView<List<MemberOverview>>(
                      value: shown,
                      onRetry: () => ref
                          .read(checkInSearchProvider.notifier)
                          .search(_search.text),
                      isEmpty: (List<MemberOverview> rows) => rows.isEmpty,
                      emptyMessage: 'Nobody matches that.',
                      emptyIcon: Icons.search_off,
                      skeleton: const SkeletonRows(count: 4, leading: 44),
                      data: (List<MemberOverview> rows) => ListView.separated(
                        // Scrolling the results is the other way the desk says
                        // it is done typing.
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(
                          Brand.spaceMd,
                          Brand.spaceSm,
                          Brand.spaceMd,
                          // Clear of the Scan button.
                          kListFabClearance,
                        ),
                        itemCount: rows.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: Brand.spaceSm),
                        itemBuilder: (BuildContext context, int index) {
                          final MemberOverview member = rows[index];
                          return _MemberCard(
                            member: member,
                            busy: busy,
                            large: rows.length == 1,
                            onCheckIn: () => _checkIn(member),
                          );
                        },
                      ),
                    )
                  : TodayCheckIns(
                      filter: today,
                      showBranch: scope.effectiveBranchIds?.length != 1,
                      trackCheckOut: trackCheckOut,
                      onRefresh: () async {
                        _refresh();
                        try {
                          await Future.wait<void>(<Future<void>>[
                            if (today != null)
                              ref.read(attendanceLogProvider(today).future),
                            ref.read(inGymNowProvider.future),
                          ]);
                        } catch (_) {
                          // Each section shows its own failure, with its own
                          // retry; a pull has nothing more to add.
                        }
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkIn(MemberOverview member, {String? overrideReason}) async {
    final scope = ref.read(branchScopeProvider);
    // The branch the desk is standing in. A selected branch wins; otherwise
    // the member's home branch, which is what a single-branch gym always
    // means.
    final branchId = scope.selectedBranchId ?? member.homeBranchId;

    final outcome = await ref
        .read(checkInControllerProvider.notifier)
        .checkIn(
          memberId: member.id,
          branchId: branchId,
          overrideReason: overrideReason,
        );

    if (!mounted) {
      return;
    }

    switch (outcome) {
      case CheckInRecorded(:final result):
        // Felt without looking: the desk's eyes are on the person.
        unawaited(HapticFeedback.mediumImpact());
        // Clear the box so the next person in the queue can be typed straight
        // away; the banner above stays until the next result replaces it.
        _search.clear();
        ref.read(checkInSearchProvider.notifier).clear();
        FocusScope.of(context).unfocus();
        setState(() => _lastResult = result);
      case CheckInDuplicate(:final result):
        final reason = await _askOverrideReason(context, result);
        if (reason != null && mounted) {
          await _checkIn(member, overrideReason: reason);
        }
      case CheckInFailed(:final failure):
        showFailureSnackBar(context, failure);
    }
  }

  Future<String?> _askOverrideReason(
    BuildContext context,
    CheckInResult result,
  ) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Already checked in today'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${result.member?.fullName ?? 'This member'} has already been '
              'checked in today. Record a second visit?',
            ),
            const SizedBox(height: Brand.spaceMd),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Reason',
                // The database refuses an override without one. That is what
                // makes it auditable rather than invisible.
                helperText: 'Required — this is recorded against the visit',
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.isNotEmpty) {
                Navigator.of(context).pop(reason);
              }
            },
            child: const Text('Check in again'),
          ),
        ],
      ),
    );
  }
}

/// Colour, icon and words for each membership state. Strong and distinct so a
/// glance across a counter reads it: good, nearly over, stopped, or paused.
({Color bg, Color fg, IconData icon}) _tone(
  ColorScheme scheme,
  CheckInBanner? banner,
) => switch (banner) {
  CheckInBanner.active => (
    bg: scheme.tertiaryContainer,
    fg: scheme.onTertiaryContainer,
    icon: Icons.check_circle,
  ),
  CheckInBanner.expiring => (
    bg: scheme.primaryContainer,
    fg: scheme.onPrimaryContainer,
    icon: Icons.schedule,
  ),
  CheckInBanner.frozen || CheckInBanner.upcoming => (
    bg: scheme.secondaryContainer,
    fg: scheme.onSecondaryContainer,
    icon: Icons.pause_circle,
  ),
  CheckInBanner.expired || CheckInBanner.none || CheckInBanner.left => (
    bg: scheme.errorContainer,
    fg: scheme.onErrorContainer,
    icon: Icons.cancel,
  ),
  null => (
    bg: scheme.surfaceContainerHighest,
    fg: scheme.onSurfaceVariant,
    icon: Icons.help_outline,
  ),
};

/// What the desk will be told once this member is checked in, worked out from
/// the overview row so the status is visible *before* the tap. The result
/// that comes back from `check_in_member` is still the authority; this only
/// mirrors its rules (expiring = within seven days of the end date).
CheckInBanner _bannerFor(MemberOverview m) {
  if (m.status == MemberStatus.left) {
    return CheckInBanner.left;
  }
  return switch (m.membershipStatus) {
    null => CheckInBanner.none,
    MembershipStatus.upcoming => CheckInBanner.upcoming,
    MembershipStatus.frozen => CheckInBanner.frozen,
    MembershipStatus.expired ||
    MembershipStatus.cancelled => CheckInBanner.expired,
    MembershipStatus.active =>
      (m.daysToExpiry != null && m.daysToExpiry! <= 7)
          ? CheckInBanner.expiring
          : CheckInBanner.active,
  };
}

/// A short, plain status for a result row: "Active", "Expires in 3 days".
String _statusLine(MemberOverview m, CheckInBanner banner) {
  final int? days = m.daysToExpiry;
  if (banner == CheckInBanner.expiring && days != null) {
    return switch (days) {
      0 => 'Expires today',
      1 => 'Expires tomorrow',
      _ => 'Expires in $days days',
    };
  }
  if (banner == CheckInBanner.expired && days != null && days < 0) {
    final int ago = -days;
    return 'Expired ${ago == 1 ? 'yesterday' : '$ago days ago'}';
  }
  return switch (banner) {
    CheckInBanner.active => 'Active',
    CheckInBanner.expiring => 'Expiring soon',
    CheckInBanner.upcoming => 'Not started yet',
    CheckInBanner.frozen => 'Frozen',
    CheckInBanner.expired => 'Expired',
    CheckInBanner.none => 'No membership',
    CheckInBanner.left => 'Has left',
  };
}

/// A search result: who, what is true about them, and one big way to check
/// them in. A lone result (the usual case after typing a phone number) gets
/// the full-width button.
class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.busy,
    required this.large,
    required this.onCheckIn,
  });

  final MemberOverview member;
  final bool busy;
  final bool large;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final CheckInBanner banner = _bannerFor(member);
    final tone = _tone(scheme, banner);
    final bool owes = member.duePaisa > 0;

    final Widget status = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Brand.spaceSm + Brand.spaceXs,
        vertical: Brand.spaceXs + 2,
      ),
      decoration: BoxDecoration(
        color: tone.bg,
        borderRadius: BorderRadius.circular(Brand.radiusLarge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(tone.icon, size: 18, color: tone.fg),
          const SizedBox(width: Brand.spaceXs + 2),
          Flexible(
            child: Text(
              _statusLine(member, banner),
              style: theme.textTheme.labelLarge?.copyWith(color: tone.fg),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    final Widget dues = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Brand.spaceSm + Brand.spaceXs,
        vertical: Brand.spaceXs + 2,
      ),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(Brand.radiusSmall),
      ),
      child: Text(
        // Surfaced before the check-in, not after: the desk can ask for the
        // money while the member is standing there.
        '${formatMoney(member.duePaisa)} outstanding',
        style: theme.textTheme.labelLarge?.copyWith(
          color: scheme.onErrorContainer,
        ),
      ),
    );

    final Widget identity = Row(
      children: <Widget>[
        MemberAvatar(fullName: member.fullName, photoPath: member.photoPath),
        const SizedBox(width: Brand.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                member.fullName,
                style: large
                    ? theme.textTheme.titleLarge
                    : theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '${member.memberCode} · ${member.phone}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );

    final Widget button = SizedBox(
      width: large ? double.infinity : null,
      height: large ? 56 : null,
      child: FilledButton(
        onPressed: busy ? null : onCheckIn,
        style: large
            ? FilledButton.styleFrom(
                textStyle: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              )
            : null,
        child: const Text('Check in'),
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            identity,
            const SizedBox(height: Brand.spaceSm + Brand.spaceXs),
            Wrap(
              spacing: Brand.spaceSm,
              runSpacing: Brand.spaceSm,
              children: <Widget>[status, if (owes) dues],
            ),
            const SizedBox(height: Brand.spaceMd),
            if (large)
              button
            else
              Align(alignment: Alignment.centerRight, child: button),
          ],
        ),
      ),
    );
  }
}

/// The big answer after a check-in: who, and the state of their membership in
/// the colour and size a desk can read from across the counter, with any dues
/// in their own block. Also carries a plain message (a refused scan, a
/// duplicate) when there is no result to show.
class CheckInOutcomeCard extends StatelessWidget {
  const CheckInOutcomeCard({
    required this.onDismiss,
    this.result,
    this.message,
    super.key,
  });

  final CheckInResult? result;
  final String? message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    // A message with no result is a refusal or a duplicate: stop-colour.
    final tone = message != null
        ? _tone(scheme, CheckInBanner.expired)
        : _tone(scheme, result?.banner);
    final String name = result?.member?.fullName ?? 'Member';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Brand.spaceMd),
      decoration: BoxDecoration(
        color: tone.bg,
        borderRadius: BorderRadius.circular(Brand.radiusLarge),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(tone.icon, size: 40, color: tone.fg),
          const SizedBox(width: Brand.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (message != null)
                  Text(
                    message!,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tone.fg,
                    ),
                  )
                else ...<Widget>[
                  Text(
                    '$name checked in',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tone.fg,
                    ),
                  ),
                  if (result?.banner != null)
                    Text(
                      checkInBannerLabel(result!.banner!),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: tone.fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if ((result?.duePaisa ?? 0) > 0) ...<Widget>[
                    const SizedBox(height: Brand.spaceSm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Brand.spaceSm + Brand.spaceXs,
                        vertical: Brand.spaceXs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.error,
                        borderRadius: BorderRadius.circular(Brand.radiusSmall),
                      ),
                      child: Text(
                        '${formatMoney(result!.duePaisa)} outstanding',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.onError,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, color: tone.fg),
            onPressed: onDismiss,
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }
}
