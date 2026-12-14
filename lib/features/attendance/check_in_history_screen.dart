// Check-in's History tab: the attendance log for a day, or a run of days.
//
// The console's `/check-in/history`. The check-in screen answers "who is at
// the door"; this answers the shift-handover question after it -- who came,
// when, how they were identified, who let them in, and what they owed when
// they did. Each name opens the member.
//
// Reads the gym's own calendar days (`attended_on`), never an instant, and the
// "today" it opens on is the org's (`todayInOrgTimezone()`), not the phone's.
// The list is paged by keyset with the true total beside it
// (`attendance_log_controller.dart`).
//
// A widget that builds a PostgREST query is a review failure (PLANNING.md §6).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/domain/format/day_window.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/attendance/attendance_load_more.dart';
import 'package:logfitness_flutter/features/attendance/attendance_log_controller.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/day_range_bar.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// The console's `ATTENDANCE_METHOD_LABELS`, word for word. Null is a row the
/// view could not name, shown as the dash the console uses.
String attendanceMethodLabel(AttendanceMethod? method) => switch (method) {
  AttendanceMethod.manual => 'Front desk',
  AttendanceMethod.qr => 'QR code',
  AttendanceMethod.card => 'Card',
  AttendanceMethod.biometric => 'Biometric',
  null => '—',
};

/// What to say about a membership that was not active when they walked in, or
/// null when it was. The snapshot taken at the door, not today's state.
String? visitMembershipWarning(MembershipStatus? status) => switch (status) {
  MembershipStatus.active => null,
  MembershipStatus.upcoming => 'Membership not started yet',
  MembershipStatus.frozen => 'Membership frozen',
  MembershipStatus.expired => 'Membership expired',
  MembershipStatus.cancelled => 'Membership cancelled',
  null => 'No membership',
};

/// The quick ranges, as the console offers them.
enum _QuickRange {
  today('Today'),
  yesterday('Yesterday'),
  last7('Last 7 days');

  const _QuickRange(this.label);
  final String label;

  DayWindow window(DateTime today) => switch (this) {
    _QuickRange.today => DayWindow.day(today),
    _QuickRange.yesterday => DayWindow.day(addDays(today, -1)),
    _QuickRange.last7 => DayWindow.lastDays(7, today),
  };
}

class CheckInHistoryScreen extends ConsumerStatefulWidget {
  const CheckInHistoryScreen({super.key});

  @override
  ConsumerState<CheckInHistoryScreen> createState() =>
      _CheckInHistoryScreenState();
}

class _CheckInHistoryScreenState extends ConsumerState<CheckInHistoryScreen> {
  /// Opens on today, the org's. Unlike the drawer this cannot be left to the
  /// database to resolve: the log is a plain table read and needs a day.
  late DayWindow _window = DayWindow.day(todayInOrgTimezone());

  @override
  Widget build(BuildContext context) {
    // The shell's branch selection is this log's filter -- a filter, never a
    // permission. RLS bounds the rows either way (`branch_scope.dart`).
    final BranchScope scope = ref.watch(branchScopeProvider);
    final DateTime today = todayInOrgTimezone();
    final AttendanceLogFilter filter = AttendanceLogFilter(
      branchIds: scope.effectiveBranchIds,
      on: _window.on,
      to: _window.to,
    );
    final AsyncValue<AttendanceLogState> log = ref.watch(
      attendanceLogProvider(filter),
    );

    // An append that failed has to be said out loud: a list that silently
    // stops growing is indistinguishable from one that has ended.
    ref.listen<AsyncValue<AttendanceLogState>>(attendanceLogProvider(filter), (
      AsyncValue<AttendanceLogState>? previous,
      AsyncValue<AttendanceLogState> next,
    ) {
      final failure = next.value?.appendFailure;
      if (failure != null && failure != previous?.value?.appendFailure) {
        showFailureSnackBar(
          context,
          failure,
          onRetry: failure.isRefusal
              ? null
              : () =>
                    ref.read(attendanceLogProvider(filter).notifier).loadMore(),
        );
      }
    });

    // Every branch the caller covers, unless it is exactly one.
    final bool showBranch = scope.effectiveBranchIds?.length != 1;
    // The console's Out column, said only when the gym records check-out
    // (`track_check_out`). Off until the setting is read: off is what an unset
    // key means.
    final bool trackCheckOut = ref.watch(trackCheckOutProvider).value ?? false;

    return Scaffold(
      body: Column(
        children: <Widget>[
          DayRangeBar(
            keyPrefix: 'check-in-history',
            title: _window.title,
            from: _window.on,
            to: _window.end,
            today: today,
            onFromPicked: (DateTime picked) =>
                setState(() => _window = _window.withFrom(picked)),
            onToPicked: (DateTime picked) =>
                setState(() => _window = _window.withTo(picked)),
            chips: <DayRangeChip>[
              for (final _QuickRange quick in _QuickRange.values)
                DayRangeChip(
                  id: quick.name,
                  label: quick.label,
                  selected: _window == quick.window(today),
                  onSelected: () =>
                      setState(() => _window = quick.window(today)),
                ),
            ],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(attendanceLogProvider(filter).notifier).refresh(),
              child: AsyncValueView<AttendanceLogState>(
                skeleton: const SkeletonRows(leading: 36),
                value: log,
                onRetry: () => ref.invalidate(attendanceLogProvider(filter)),
                isEmpty: (AttendanceLogState state) => state.rows.isEmpty,
                emptyMessage: _window.isSpan
                    ? 'Nobody checked in from ${formatPlainDate(_window.on)} '
                          'to ${formatPlainDate(_window.end)}.'
                    : 'Nobody checked in on ${formatPlainDate(_window.on)}.',
                data: (AttendanceLogState state) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: <Widget>[
                    _Counts(state: state),
                    for (final AttendanceDetail visit
                        in state.rows) ...<Widget>[
                      VisitTile(
                        visit: visit,
                        showBranch: showBranch,
                        showDate: _window.isSpan,
                        showOut: trackCheckOut,
                      ),
                      const Divider(height: 1),
                    ],
                    AttendanceLoadMore(
                      state: state,
                      noun: 'check-ins',
                      onLoadMore: () => ref
                          .read(attendanceLogProvider(filter).notifier)
                          .loadMore(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The console's two tiles: every check-in in the window, and how many
/// different people they were.
class _Counts extends StatelessWidget {
  const _Counts({required this.state});

  final AttendanceLogState state;

  @override
  Widget build(BuildContext context) {
    // People among the rows loaded, which is all of them once the list has
    // ended. While more remain it is a floor, and says so.
    final int people = <String>{
      for (final AttendanceDetail visit in state.rows) visit.memberId,
    }.length;

    return Padding(
      padding: const EdgeInsets.all(Brand.spaceMd),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _CountTile(
              label: 'Check-ins',
              value: '${state.total}',
              valueKey: const ValueKey<String>('check-in-history-checkins'),
            ),
          ),
          const SizedBox(width: Brand.spaceSm),
          Expanded(
            child: _CountTile(
              label: state.hasMore
                  ? 'Different members so far'
                  : 'Different members',
              value: '$people',
              valueKey: const ValueKey<String>('check-in-history-people'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              value,
              key: valueKey,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One check-in: when, who, how, who let them in -- and the two things worth
/// noticing on a handover, an override and money owed at the door. The
/// check-in screen's list of today uses it too.
class VisitTile extends ConsumerWidget {
  const VisitTile({
    required this.visit,
    required this.showBranch,
    required this.showDate,
    required this.showOut,
    this.showMembershipState = false,
    super.key,
  });

  final AttendanceDetail visit;
  final bool showBranch;
  final bool showDate;
  final bool showOut;

  /// Also say when the membership was not active at the door.
  final bool showMembershipState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The console's `canOpenMember` (`members.view`).
    final bool canOpenMember = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.lookUpMember);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final DateTime? at = visit.checkedInAt;
    final DateTime? out = visit.checkedOutAt;
    final int due = visit.duePaisaAtCheckin ?? 0;
    final String? warning = showMembershipState
        ? visitMembershipWarning(visit.membershipStatusAtCheckin)
        : null;

    return InkWell(
      onTap: !canOpenMember
          ? null
          : () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => MemberDetailScreen(memberId: visit.memberId),
              ),
            ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Brand.spaceMd,
          vertical: Brand.spaceSm + Brand.spaceXs,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: showDate ? 84 : 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    at == null ? '—' : formatTime(at),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  if (showDate && at != null)
                    Text(formatDate(at), style: muted),
                ],
              ),
            ),
            const SizedBox(width: Brand.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    visit.fullName ?? 'Member',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (visit.memberCode != null)
                    Text(visit.memberCode!, style: muted),
                  Text(
                    <String>[
                      attendanceMethodLabel(visit.method),
                      if (showBranch && visit.branchName != null)
                        visit.branchName!,
                      visit.checkedInByLabel,
                      if (showOut && out != null) 'Out ${formatTime(out)}',
                    ].join(' · '),
                    style: muted,
                  ),
                  if (warning != null)
                    Padding(
                      padding: const EdgeInsets.only(top: Brand.spaceXs),
                      child: Text(
                        warning,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (visit.wasOverridden)
                    Padding(
                      padding: const EdgeInsets.only(top: Brand.spaceXs),
                      child: Text(
                        visit.overrideReason == null
                            ? 'Override'
                            : 'Override — ${visit.overrideReason}',
                        // The row a manager looks for when a month's numbers
                        // do not add up.
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (due > 0) ...<Widget>[
              const SizedBox(width: Brand.spaceSm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text('Dues then', style: muted),
                  Text(
                    // Money is integer paisa everywhere but here, the render
                    // boundary (CLAUDE.md).
                    formatMoney(due),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
