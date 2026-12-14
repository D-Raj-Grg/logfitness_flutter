// Trainer utilization: class fill, attendance and personal-training hours.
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

class TrainersReportScreen extends ConsumerStatefulWidget {
  const TrainersReportScreen({super.key});

  @override
  ConsumerState<TrainersReportScreen> createState() =>
      _TrainersReportScreenState();
}

class _TrainersReportScreenState extends ConsumerState<TrainersReportScreen> {
  PeriodChoice _choice = const PeriodChoice();

  @override
  Widget build(BuildContext context) {
    final BranchScope scope = ref.watch(branchScopeProvider);
    final ReportPeriod period = _choice.resolve(todayInOrgTimezone());
    final ReportQuery query = ReportQuery(
      branchIds: scope.effectiveBranchIds,
      period: period,
    );
    final AsyncValue<List<TrainerRow>> data = ref.watch(
      trainersProvider(query),
    );
    final List<TrainerRow>? rows = data.hasError ? null : data.value;

    return ReportScaffold(
      title: 'Trainer utilization',
      description: 'Class fill, attendance and personal-training hours.',
      action: CsvButton(
        export: rows == null
            ? null
            : (
                fileName: csvFileName(
                  'trainers',
                  oneBranch: scope.selectedBranchId != null,
                  from: period.from,
                  to: period.to,
                ),
                table: () => trainersCsv(rows),
              ),
      ),
      onRefresh: () => ref.refresh(trainersProvider(query).future),
      children: <Widget>[
        PeriodPicker(
          choice: _choice,
          grouped: false,
          onChanged: (PeriodChoice c) => setState(() => _choice = c),
        ),
        ...reportBody<List<TrainerRow>>(
          data,
          onRetry: () => ref.invalidate(trainersProvider(query)),
          data: _body,
        ),
      ],
    );
  }

  List<Widget> _body(List<TrainerRow> rows) {
    if (rows.isEmpty) {
      // An empty report is usually one nobody has fed yet: say what feeds it.
      return const <Widget>[
        ReportEmpty(
          'No classes or personal-training sessions in this period.\n\n'
          'This report fills in from classes that have a trainer assigned and '
          'from personal-training sessions, both set up on the web console. PT '
          'hours count once a session is marked completed. If you already run '
          'these, try a longer period.',
        ),
      ];
    }
    final bars = trainerBars(rows);
    return <Widget>[
      const SectionTitle('Hours by trainer'),
      Padding(
        padding: reportGutter,
        child: BarList(items: bars.hours),
      ),
      if (bars.fill.isNotEmpty) ...<Widget>[
        const SectionTitle('How full their classes are'),
        Padding(
          padding: reportGutter,
          child: BarList(items: bars.fill),
        ),
      ],
      const SectionTitle('Details'),
      for (final TrainerRow row in rows)
        ReportRow(
          title: row.trainerName,
          details: <String>[
            row.branchName,
            'Classes ${row.classesHeld} · Class hours '
                '${plainNumber(row.classHours)}',
            'Fill ${row.seatsFilled}/${row.seatsAvailable} '
                '(${plainNumber(row.fillPct)}%) · Attended ${row.attended} · '
                'No-shows ${row.noShows}',
            'PT done ${row.ptCompleted} · PT hours '
                '${plainNumber(row.ptHours)}',
          ],
        ),
    ];
  }
}
