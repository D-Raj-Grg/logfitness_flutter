// The Reports destination: a way into every report, then the console's
// overview (`reports_overview`) -- who to contact today, and how the gym is
// doing.
//
// The overview is one heavy read, so it waits until the destination is first on
// screen (the shell keeps hidden destinations mounted), and is read again each
// time somebody comes back to it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/payments/arrears_screen.dart';
import 'package:logfitness_flutter/features/reports/absent_report_screen.dart';
import 'package:logfitness_flutter/features/reports/attendance_report_screen.dart';
import 'package:logfitness_flutter/features/reports/contact_list_screen.dart';
import 'package:logfitness_flutter/features/reports/movement_screen.dart';
import 'package:logfitness_flutter/features/reports/plans_report_screen.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';
import 'package:logfitness_flutter/features/reports/report_providers.dart';
import 'package:logfitness_flutter/features/reports/revenue_screen.dart';
import 'package:logfitness_flutter/features/reports/trainers_report_screen.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_charts.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_widgets.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/destination_visibility.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

class ReportsHomeScreen extends ConsumerStatefulWidget {
  const ReportsHomeScreen({super.key});

  @override
  ConsumerState<ReportsHomeScreen> createState() => _ReportsHomeScreenState();
}

class _ReportsHomeScreenState extends ConsumerState<ReportsHomeScreen>
    with DestinationVisibility<ReportsHomeScreen> {
  bool _seen = false;

  @override
  String get destinationId => 'reports';

  @override
  void onVisibilityChanged(bool visible, {required bool first}) {
    if (!visible) return;
    if (_seen) {
      ref.invalidate(overviewProvider);
    } else {
      setState(() => _seen = true);
    }
  }

  void _open(Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final BranchScope scope = ref.watch(branchScopeProvider);
    final Set<StaffCapability> can = ref.watch(staffCapabilitiesProvider);
    // `payments.view`, as the console's collection and arrears links.
    final bool money = can.contains(StaffCapability.viewTodaysCollection);
    final ReportQuery query = ReportQuery(branchIds: scope.effectiveBranchIds);

    final List<(String, IconData, VoidCallback)> reports =
        <(String, IconData, VoidCallback)>[
          (
            'Absent members',
            Icons.person_off_outlined,
            () => _open(const AbsentReportScreen()),
          ),
          if (money)
            (
              'Daily collection',
              Icons.point_of_sale_outlined,
              () => ref
                  .read(activeStaffDestinationProvider.notifier)
                  .select('collection'),
            ),
          if (money)
            (
              'Arrears',
              Icons.money_off_outlined,
              () => _open(const ArrearsScreen()),
            ),
          (
            'Revenue',
            Icons.payments_outlined,
            () => _open(const RevenueReportScreen()),
          ),
          (
            'Membership movement',
            Icons.swap_vert,
            () => _open(const MovementReportScreen()),
          ),
          (
            'Attendance',
            Icons.how_to_reg_outlined,
            () => _open(const AttendanceReportScreen()),
          ),
          (
            'Trainer utilization',
            Icons.sports_outlined,
            () => _open(const TrainersReportScreen()),
          ),
          (
            'Plan mix',
            Icons.pie_chart_outline,
            () => _open(const PlansReportScreen()),
          ),
        ];

    final List<Widget> children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Brand.spaceMd,
          Brand.spaceMd,
          Brand.spaceMd,
          0,
        ),
        child: _ReportLinks(reports),
      ),
      if (!_seen)
        const SkeletonRows(count: 4)
      else
        ...reportBody<ReportsOverview>(
          ref.watch(overviewProvider(query)),
          onRetry: () => ref.invalidate(overviewProvider(query)),
          data: (ReportsOverview data) => _overview(data, can),
        ),
    ];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(overviewProvider(query).future),
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: Brand.spaceXl),
          itemCount: children.length,
          itemBuilder: (_, int i) => children[i],
        ),
      ),
    );
  }

  List<Widget> _overview(ReportsOverview data, Set<StaffCapability> can) {
    final bool money = can.contains(StaffCapability.viewTodaysCollection);
    final List<ContactList> lists = contactLists(
      data,
      canVisitors: can.contains(StaffCapability.walkInSignup),
    );
    final MonthMovement? thisMonth = data.movement
        .where(
          (MonthMovement m) =>
              m.month.year == data.today.year &&
              m.month.month == data.today.month,
        )
        .firstOrNull;
    final funnel = walkinFunnel(data.walkins);
    final bool anyWeek = data.weeklyCollections.any((w) => w.paisa != 0);
    final bool anyMonth = data.movement.any(
      (MonthMovement m) => m.newMembers != 0 || m.lost != 0,
    );

    Widget link(String label, Widget screen) => Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Brand.spaceXs),
        child: TextButton(onPressed: () => _open(screen), child: Text(label)),
      ),
    );

    return <Widget>[
      const SectionTitle('Contact today'),
      for (final ContactList list in lists)
        ReportRow(
          key: ValueKey<String>('contact-${list.kind.name}'),
          title: list.title,
          value: '${list.count}',
          strong: true,
          details: <String>[list.stake],
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(ContactListScreen(list: list)),
        ),
      const SectionTitle('Money'),
      StatGrid(<Stat>[
        (
          label: 'Collected this month',
          value: formatMoney(data.monthCollectedPaisa),
          hint: monthChange(data.monthCollectedPaisa, data.monthPreviousPaisa),
        ),
      ]),
      Padding(
        padding: reportGutter.copyWith(top: Brand.spaceSm),
        child: StatTile((
          label: 'Dues outstanding',
          value: formatMoney(data.duesPaisa),
          hint:
              'Owed by ${plural(data.duesCount, 'member')}'
              '${money ? ' · see arrears' : ''}',
        ), onTap: money ? () => _open(const ArrearsScreen()) : null),
      ),
      const SectionTitle(
        'Weekly collections',
        description:
            'Last 12 weeks. The faded bar is this week, still unfinished. '
            'Records start in September 2026, so earlier weeks are not a true '
            'low.',
      ),
      Padding(
        padding: reportGutter,
        child: !anyWeek
            ? const Text('Nothing has been collected in the last 12 weeks.')
            : SeriesChart(
                series: const <String>['Collected'],
                fadeLast: true,
                format: (num v) => formatMoney(v.toInt()),
                axisFormat: compactRupees,
                points: <ChartPoint>[
                  for (final (int i, WeekCollection w)
                      in data.weeklyCollections.indexed)
                    (
                      tick: bucketTick(w.week, ReportGroup.week),
                      title:
                          '${bucketTitle(w.week, ReportGroup.week)}'
                          '${i == data.weeklyCollections.length - 1 ? ' (so far)' : ''}',
                      values: <num>[w.paisa],
                    ),
                ],
              ),
      ),
      link('Revenue report', const RevenueReportScreen()),
      const SectionTitle('Members'),
      StatGrid(<Stat>[
        (
          label: 'Active now',
          value: '${data.activeMembers}',
          hint: thisMonth == null
              ? null
              : 'This month so far: ${thisMonth.newMembers} new, '
                    '${thisMonth.lost} lost',
        ),
      ]),
      const SectionTitle(
        'New and lost members each month',
        description:
            'Renewals are not counted as new. The current month is still '
            'running. Many existing members were entered in September 2026, so '
            'that month is not real growth.',
      ),
      Padding(
        padding: reportGutter,
        child: !anyMonth
            ? const Text('No new or lost members in the last six months.')
            : SeriesChart(
                series: const <String>['New', 'Lost'],
                format: plainNumber,
                points: <ChartPoint>[
                  for (final MonthMovement m in data.movement)
                    (
                      tick: monthName(m.month),
                      title: monthName(m.month, long: true),
                      values: <num>[m.newMembers, m.lost],
                    ),
                ],
              ),
      ),
      link('Movement report', const MovementReportScreen()),
      const SectionTitle(
        'Busy hours',
        description:
            'Check-ins by day and hour, last 60 days. Plan staff and classes '
            'around it.',
      ),
      Padding(
        padding: reportGutter,
        child: VisitHeatmap(cells: data.heatmap),
      ),
      link('Attendance report', const AttendanceReportScreen()),
      SectionTitle('Walk-ins to members', description: funnel.description),
      Padding(
        padding: reportGutter,
        child: BarList(
          items: funnel.bars,
          empty: 'No walk-ins recorded in the last 90 days.',
        ),
      ),
    ];
  }
}

/// The reports, two to a row.
class _ReportLinks extends StatelessWidget {
  const _ReportLinks(this.reports);

  final List<(String, IconData, VoidCallback)> reports;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final bool two =
            MediaQuery.textScalerOf(context).scale(1) <= 1.3 &&
            box.maxWidth >= 300;
        return Wrap(
          spacing: Brand.spaceSm,
          runSpacing: Brand.spaceSm,
          children: <Widget>[
            for (final (String title, IconData icon, VoidCallback open)
                in reports)
              SizedBox(
                width: two ? (box.maxWidth - Brand.spaceSm) / 2 : box.maxWidth,
                child: Material(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(Brand.radiusMedium),
                  child: InkWell(
                    key: ValueKey<String>('report-$title'),
                    borderRadius: BorderRadius.circular(Brand.radiusMedium),
                    onTap: open,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Brand.spaceSm + Brand.spaceXs,
                          vertical: Brand.spaceSm,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              icon,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: Brand.spaceSm),
                            Expanded(
                              child: Text(
                                title,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
