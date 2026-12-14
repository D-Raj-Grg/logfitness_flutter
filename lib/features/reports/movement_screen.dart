// Membership movement: new, renewed, expired and churned by period and branch.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/reports/report_csv.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';
import 'package:logfitness_flutter/features/reports/report_providers.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_charts.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_widgets.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

class MovementReportScreen extends ConsumerStatefulWidget {
  const MovementReportScreen({super.key});

  @override
  ConsumerState<MovementReportScreen> createState() =>
      _MovementReportScreenState();
}

class _MovementReportScreenState extends ConsumerState<MovementReportScreen> {
  PeriodChoice _choice = const PeriodChoice();

  @override
  Widget build(BuildContext context) {
    final BranchScope scope = ref.watch(branchScopeProvider);
    final ReportPeriod period = _choice.resolve(todayInOrgTimezone());
    final ReportQuery query = ReportQuery(
      branchIds: scope.effectiveBranchIds,
      period: period,
    );
    final AsyncValue<List<MovementRow>> data = ref.watch(
      movementProvider(query),
    );
    final List<MovementRow>? rows = data.hasError ? null : data.value;

    return ReportScaffold(
      title: 'Membership movement',
      description:
          'New, renewed, expired and churned members. New is a first '
          'membership; churned ended with nothing bought since.',
      action: CsvButton(
        export: rows == null
            ? null
            : (
                fileName: csvFileName(
                  'movement',
                  oneBranch: scope.selectedBranchId != null,
                  from: period.from,
                  to: period.to,
                ),
                table: () => movementCsv(rows),
              ),
      ),
      onRefresh: () => ref.refresh(movementProvider(query).future),
      children: <Widget>[
        PeriodPicker(
          choice: _choice,
          onChanged: (PeriodChoice c) => setState(() => _choice = c),
        ),
        ...reportBody<List<MovementRow>>(
          data,
          onRetry: () => ref.invalidate(movementProvider(query)),
          data: (List<MovementRow> rows) => _body(rows, period),
        ),
      ],
    );
  }

  List<Widget> _body(List<MovementRow> rows, ReportPeriod period) {
    if (rows.isEmpty) {
      return <Widget>[
        ReportEmpty('No membership movement between ${period.title}.'),
      ];
    }
    final MovementSummary summary = MovementSummary(rows, period);
    return <Widget>[
      StatGrid(summary.stats),
      SectionTitle(
        'Joined against lost, by ${summary.group.name}',
        description:
            'Recent losses can still renew. Call them while it is fresh.',
      ),
      Padding(
        padding: reportGutter,
        child: SeriesChart(
          series: const <String>['Joined', 'Lost'],
          format: plainNumber,
          points: <ChartPoint>[
            for (final p in summary.points)
              (
                tick: bucketTick(p.period, summary.group),
                title: bucketTitle(p.period, summary.group),
                values: <num>[p.joined, p.lost],
              ),
          ],
        ),
      ),
      const SectionTitle(
        'Details',
        description: 'Joined in the chart is new plus renewals.',
      ),
      for (final MovementRow row in rows)
        ReportRow(
          title: formatPlainDate(row.period),
          details: <String>[
            row.branchName,
            'New ${row.newMembers} · Renewals ${row.renewals} · '
                'Expiries ${row.expiries} · Churned ${row.churned}',
          ],
        ),
    ];
  }
}
