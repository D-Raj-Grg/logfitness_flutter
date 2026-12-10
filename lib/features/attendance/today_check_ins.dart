// What the check-in screen shows while nothing is being searched for: today's
// check-ins, newest first, and above them -- for a gym that records check-out
// -- who is in the gym now.
//
// The data and the rows are "Who came"'s (`attendanceLogProvider`,
// `VisitTile`). A visit recorded by the door reader is in that log like any
// other, which the screen's old list of its own check-ins never showed.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/attendance/attendance_load_more.dart';
import 'package:logfitness_flutter/features/attendance/attendance_log_controller.dart';
import 'package:logfitness_flutter/features/attendance/in_gym_now_section.dart';
import 'package:logfitness_flutter/features/attendance/who_came_screen.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';

const Key todaySummaryKey = Key('today-check-ins-summary');

const String kNobodyTodayMessage = 'No one has checked in yet today';

class TodayCheckIns extends ConsumerWidget {
  const TodayCheckIns({
    required this.filter,
    required this.showBranch,
    required this.trackCheckOut,
    required this.onRefresh,
    super.key,
  });

  /// Today's log, or null for someone who may not read it (`checkin.view`).
  final AttendanceLogFilter? filter;

  final bool showBranch;

  /// Whether to show "In the gym now", and each visit's Out time.
  final bool trackCheckOut;

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AttendanceLogFilter? today = filter;

    if (today == null && !trackCheckOut) {
      return const SingleChildScrollView(
        child: EmptyView(
          message: 'Type a phone number to find a member.',
          icon: Icons.dialpad,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        // A short list still pulls to refresh.
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        // Clear of the Scan button.
        padding: const EdgeInsets.only(bottom: Brand.spaceXl * 3),
        children: <Widget>[
          if (trackCheckOut) const InGymNowSection(),
          if (today != null) ..._log(context, ref, today),
        ],
      ),
    );
  }

  List<Widget> _log(
    BuildContext context,
    WidgetRef ref,
    AttendanceLogFilter today,
  ) {
    final AsyncValue<AttendanceLogState> log = ref.watch(
      attendanceLogProvider(today),
    );
    final AttendanceLogState? state = log.value;
    void retry() => ref.invalidate(attendanceLogProvider(today));

    // Rows already read stay on screen through a re-read, and through one
    // that fails.
    if (state == null) {
      return <Widget>[
        if (log.hasError)
          FailureView(
            failure: mapError(log.error!, log.stackTrace!),
            onRetry: retry,
          )
        else
          const LoadingView(),
      ];
    }

    final ThemeData theme = Theme.of(context);

    // People, not taps, once every row is here; a second visit is not a
    // second person.
    final String summary = state.hasMore
        ? '${state.total} check-ins today'
        : '${<String>{for (final AttendanceDetail v in state.rows) v.memberId}.length} came today';

    return <Widget>[
      if (log.hasError)
        ListTile(
          leading: Icon(Icons.sync_problem, color: theme.colorScheme.error),
          title: const Text('Could not refresh this list'),
          trailing: TextButton(onPressed: retry, child: const Text('Retry')),
        ),
      if (state.rows.isEmpty)
        const EmptyView(
          message: kNobodyTodayMessage,
          icon: Icons.how_to_reg_outlined,
        )
      else ...<Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            Brand.spaceSm,
            Brand.spaceMd,
            Brand.spaceXs,
          ),
          child: Text(
            summary,
            key: todaySummaryKey,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        for (final AttendanceDetail visit in state.rows) ...<Widget>[
          VisitTile(
            key: ValueKey<String>(visit.id),
            visit: visit,
            showBranch: showBranch,
            showDate: false,
            showOut: trackCheckOut,
            showMembershipState: true,
          ),
          const Divider(height: 1),
        ],
        if (state.hasMore)
          AttendanceLoadMore(
            state: state,
            noun: 'check-ins',
            onLoadMore: () =>
                ref.read(attendanceLogProvider(today).notifier).loadMore(),
          ),
      ],
    ];
  }
}
