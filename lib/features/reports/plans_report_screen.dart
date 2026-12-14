// Plan mix: active memberships and their value after discount, by plan.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/reports/report_csv.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/report_providers.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_charts.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_widgets.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

class PlansReportScreen extends ConsumerWidget {
  const PlansReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BranchScope scope = ref.watch(branchScopeProvider);
    final ReportQuery query = ReportQuery(branchIds: scope.effectiveBranchIds);
    final AsyncValue<List<PlanMixRow>> data = ref.watch(planMixProvider(query));
    final List<PlanMixRow>? rows = data.hasError ? null : data.value;

    return ReportScaffold(
      title: 'Plan mix',
      description:
          'Active memberships and their value after discount by plan. Share '
          "is each plan's slice of its own branch's active memberships.",
      action: CsvButton(
        export: rows == null
            ? null
            : (
                fileName: csvUndatedFileName(
                  'plans',
                  oneBranch: scope.selectedBranchId != null,
                  today: todayInOrgTimezone(),
                ),
                table: () => plansCsv(rows),
              ),
      ),
      onRefresh: () => ref.refresh(planMixProvider(query).future),
      children: reportBody<List<PlanMixRow>>(
        data,
        onRetry: () => ref.invalidate(planMixProvider(query)),
        data: _body,
      ),
    );
  }

  List<Widget> _body(List<PlanMixRow> rows) {
    if (rows.isEmpty) {
      return const <Widget>[ReportEmpty('No active memberships.')];
    }
    final PlanSummary summary = PlanSummary(rows);
    final List<PlanBranch> branches = planBranches(rows);
    return <Widget>[
      StatGrid(summary.stats),
      const SectionTitle(
        'Where members are',
        description: 'Active memberships by plan.',
      ),
      Padding(
        padding: reportGutter,
        child: BarList(items: summary.byActive),
      ),
      const SectionTitle(
        'Where the value is',
        description:
            'Price after discount of active memberships. Not cash collected, '
            'and longer plans count in full.',
      ),
      Padding(
        padding: reportGutter,
        child: BarList(items: summary.byValue),
      ),
      if (summary.advice.isNotEmpty) ...<Widget>[
        const SectionTitle('What to do with this'),
        for (final String line in summary.advice)
          Padding(padding: reportGutter.copyWith(bottom: 8), child: Text(line)),
      ],
      for (final PlanBranch branch in branches) ...<Widget>[
        SectionTitle(branches.length > 1 ? branch.name : 'Details'),
        for (final PlanMixRow row in branch.rows)
          ReportRow(
            title: row.planName,
            value: formatMoney(row.revenuePaisa),
            details: <String>[
              '${capitalise(row.planKind)} · ${row.activeMemberships} active · '
                  'Share ${branch.share(row)}',
            ],
          ),
      ],
    ];
  }
}
