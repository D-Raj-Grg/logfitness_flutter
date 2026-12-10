// Revenue: gross, refunds, reversals and net by period, branch and method.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/reports/report_csv.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';
import 'package:logfitness_flutter/features/reports/report_providers.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_charts.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_widgets.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

class RevenueReportScreen extends ConsumerStatefulWidget {
  const RevenueReportScreen({super.key});

  @override
  ConsumerState<RevenueReportScreen> createState() =>
      _RevenueReportScreenState();
}

class _RevenueReportScreenState extends ConsumerState<RevenueReportScreen> {
  PeriodChoice _choice = const PeriodChoice();

  @override
  Widget build(BuildContext context) {
    final BranchScope scope = ref.watch(branchScopeProvider);
    final DateTime today = todayInOrgTimezone();
    final ReportPeriod period = _choice.resolve(today);
    final ReportQuery query = ReportQuery(
      branchIds: scope.effectiveBranchIds,
      period: period,
      today: today,
    );
    final AsyncValue<RevenueData> data = ref.watch(revenueProvider(query));
    final List<RevenueRow>? rows = data.hasError ? null : data.value?.rows;

    return ReportScaffold(
      title: 'Revenue',
      description: 'Gross, refunds, reversals and net.',
      action: CsvButton(
        export: rows == null
            ? null
            : (
                fileName: csvFileName(
                  'revenue',
                  oneBranch: scope.selectedBranchId != null,
                  from: period.from,
                  to: period.to,
                ),
                table: () => revenueCsv(rows),
              ),
      ),
      onRefresh: () => ref.refresh(revenueProvider(query).future),
      children: <Widget>[
        PeriodPicker(
          choice: _choice,
          onChanged: (PeriodChoice c) => setState(() => _choice = c),
        ),
        ...reportBody<RevenueData>(
          data,
          onRetry: () => ref.invalidate(revenueProvider(query)),
          data: (RevenueData d) => _body(d, period.upTo(today)),
        ),
      ],
    );
  }

  List<Widget> _body(RevenueData data, ReportPeriod period) {
    final List<RevenueRow> rows = data.rows;
    if (rows.isEmpty) {
      return <Widget>[ReportEmpty('No revenue between ${period.title}.')];
    }
    final RevenueSummary summary = RevenueSummary(
      rows,
      previousNet: data.previousNet,
      period: period,
    );
    final RevenueTotals totals = revenueTotals(rows);
    String breakdown(int gross, int refunds, int reversals) =>
        'Gross ${formatMoney(gross)} · Refunds ${formatMoney(refunds)} · '
        'Reversals ${formatMoney(reversals)}';

    return <Widget>[
      StatGrid(summary.stats),
      SectionTitle(
        'Net collected by ${summary.group.name}',
        description: summary.group == ReportGroup.day
            ? 'After refunds and reversals.'
            : 'After refunds and reversals. The first and last '
                  '${summary.group.name} may be partial.',
      ),
      Padding(
        padding: reportGutter,
        child: SeriesChart(
          series: const <String>['Net'],
          format: (num v) => formatMoney(v.toInt()),
          axisFormat: compactRupees,
          points: <ChartPoint>[
            for (final p in summary.points)
              (
                tick: bucketTick(p.period, summary.group),
                title: bucketTitle(p.period, summary.group),
                values: <num>[p.paisa],
              ),
          ],
        ),
      ),
      const SectionTitle(
        'How members paid',
        description: 'Net by payment method.',
      ),
      Padding(
        padding: reportGutter,
        child: BarList(items: summary.methods),
      ),
      if (summary.branches.length > 1) ...<Widget>[
        const SectionTitle('Branches', description: 'Net by branch.'),
        Padding(
          padding: reportGutter,
          child: BarList(items: summary.branches),
        ),
      ],
      const SectionTitle('Details'),
      ReportRow(
        title: 'Total',
        value: formatMoney(totals.net),
        strong: true,
        details: <String>[
          breakdown(totals.gross, totals.refunds, totals.reversals),
          plural(totals.txns, 'transaction'),
        ],
      ),
      for (final RevenueRow row in rows)
        ReportRow(
          title: formatPlainDate(row.period),
          value: formatMoney(row.netPaisa),
          details: <String>[
            '${row.branchName} · ${capitalise(row.method)} · '
                '${plural(row.txnCount, 'transaction')}',
            breakdown(row.grossPaisa, row.refundsPaisa, row.reversalsPaisa),
          ],
        ),
    ];
  }
}
