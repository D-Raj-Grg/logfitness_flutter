// Attendance: how many members came, when they come, and who is behind a row.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/attendance/attendance_log_controller.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/reports/report_csv.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';
import 'package:logfitness_flutter/features/reports/report_providers.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_charts.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_widgets.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

class AttendanceReportScreen extends ConsumerStatefulWidget {
  const AttendanceReportScreen({super.key});

  @override
  ConsumerState<AttendanceReportScreen> createState() =>
      _AttendanceReportScreenState();
}

class _AttendanceReportScreenState
    extends ConsumerState<AttendanceReportScreen> {
  PeriodChoice _choice = const PeriodChoice();

  @override
  Widget build(BuildContext context) {
    final BranchScope scope = ref.watch(branchScopeProvider);
    final DateTime today = todayInOrgTimezone();
    final ReportPeriod period = _choice.resolve(today);
    final ReportQuery query = ReportQuery(
      branchIds: scope.effectiveBranchIds,
      period: period,
    );
    final AsyncValue<AttendanceData> data = ref.watch(
      attendanceReportProvider(query),
    );
    final List<AttendanceTrendRow>? rows = data.hasError
        ? null
        : data.value?.rows;
    // `checkin.view`, as the console's check-in history.
    final bool canSeeWho = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.viewCheckIns);

    return ReportScaffold(
      title: 'Attendance',
      description: 'How many members came.',
      action: CsvButton(
        export: rows == null
            ? null
            : (
                fileName: csvFileName(
                  'attendance',
                  oneBranch: scope.selectedBranchId != null,
                  from: period.from,
                  to: period.to,
                ),
                table: () => attendanceCsv(rows),
              ),
      ),
      onRefresh: () => ref.refresh(attendanceReportProvider(query).future),
      children: <Widget>[
        PeriodPicker(
          choice: _choice,
          onChanged: (PeriodChoice c) => setState(() => _choice = c),
        ),
        ...reportBody<AttendanceData>(
          data,
          onRetry: () => ref.invalidate(attendanceReportProvider(query)),
          data: (AttendanceData d) => _body(d, period, today, canSeeWho),
        ),
      ],
    );
  }

  List<Widget> _body(
    AttendanceData data,
    ReportPeriod period,
    DateTime today,
    bool canSeeWho,
  ) {
    if (data.rows.isEmpty) {
      return <Widget>[ReportEmpty('No check-ins between ${period.title}.')];
    }
    final AttendanceSummary summary = AttendanceSummary(
      data.visits,
      from: period.from,
      to: period.to,
      today: today,
    );
    final ReportGroup group = period.groupBy;

    return <Widget>[
      StatGrid(summary.stats),
      const SectionTitle('When members come'),
      Padding(
        padding: reportGutter,
        child: VisitHeatmap(cells: summary.cells),
      ),
      if (summary.weekdays case final List<BarItem> weekdays) ...<Widget>[
        const SectionTitle(
          'Average visits by weekday',
          description:
              'Averaged over every such day in the period, closed days '
              'included.',
        ),
        Padding(
          padding: reportGutter,
          child: BarList(items: weekdays),
        ),
      ],
      const SectionTitle('Visits over time'),
      Padding(
        padding: reportGutter,
        child: SeriesChart(
          style: ChartStyle.lines,
          series: const <String>['Check-ins', 'Distinct members'],
          format: plainNumber,
          points: <ChartPoint>[
            for (final p in trendPoints(data.rows))
              (
                tick: bucketTick(p.period, group),
                title: bucketTitle(p.period, group),
                values: <num>[p.checkIns, p.members],
              ),
          ],
        ),
      ),
      SectionTitle(
        'Details',
        description:
            'A ${group.name} with no check-ins is not listed.'
            '${canSeeWho ? ' Tap a row to see who came.' : ''}',
      ),
      for (final AttendanceTrendRow row in data.rows)
        ReportRow(
          title: group == ReportGroup.day
              ? formatPlainDate(row.period)
              : 'Starting ${formatPlainDate(row.period)}',
          details: <String>[
            row.branchName,
            'Visits ${row.checkIns} · Different members '
                '${row.distinctMembers}',
          ],
          trailing: canSeeWho ? const Icon(Icons.chevron_right) : null,
          onTap: !canSeeWho
              ? null
              : () {
                  final days = bucketDays(row.period, period);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => WhoCameScreen(
                        branchId: row.branchId,
                        branchName: row.branchName,
                        on: days.on,
                        to: days.to,
                      ),
                    ),
                  );
                },
        ),
    ];
  }
}

/// The people behind one attendance row: that branch, those days.
class WhoCameScreen extends ConsumerWidget {
  const WhoCameScreen({
    required this.branchId,
    required this.branchName,
    required this.on,
    required this.to,
    super.key,
  });

  final String branchId;
  final String branchName;
  final DateTime on;
  final DateTime to;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AttendanceLogFilter filter = AttendanceLogFilter(
      branchIds: <String>[branchId],
      on: on,
      to: to == on ? null : to,
    );
    final AsyncValue<AttendanceLogState> log = ref.watch(
      attendanceLogProvider(filter),
    );
    final bool canOpen = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.lookUpMember);
    final String days = to == on
        ? formatPlainDate(on)
        : '${formatPlainDate(on)} – ${formatPlainDate(to)}';

    final List<Widget> children = <Widget>[
      SectionTitle(branchName, description: days),
      ...reportBody<AttendanceLogState>(
        log,
        onRetry: () => ref.invalidate(attendanceLogProvider(filter)),
        data: (AttendanceLogState state) => <Widget>[
          if (state.rows.isEmpty) const ReportEmpty('Nobody checked in.'),
          for (final AttendanceDetail visit in state.rows)
            ReportRow(
              title: visit.fullName ?? visit.memberCode ?? 'Member',
              details: <String>[
                <String>[
                  ?visit.memberCode,
                  if (visit.checkedInAt != null)
                    formatDateTime(visit.checkedInAt!),
                ].join(' · '),
              ],
              onTap: !canOpen
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            MemberDetailScreen(memberId: visit.memberId),
                      ),
                    ),
            ),
          if (state.appendFailure != null)
            Padding(
              padding: reportGutter,
              child: Text(state.appendFailure!.message),
            ),
          if (state.hasMore)
            Center(
              child: TextButton(
                onPressed: state.loadingMore
                    ? null
                    : () => ref
                          .read(attendanceLogProvider(filter).notifier)
                          .loadMore(),
                child: Text(
                  'Show more (${state.rows.length} of ${state.total})',
                ),
              ),
            ),
        ],
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Who came')),
      body: SafeArea(
        child: ListView.builder(
          itemCount: children.length,
          itemBuilder: (_, int i) => children[i],
        ),
      ),
    );
  }
}
