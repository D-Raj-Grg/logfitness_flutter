// The reads behind the report screens. Declared by hand: no codegen.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/data/reports/reports_repository.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';

/// A family key. `branchIds` null means "let RLS bound it".
@immutable
class ReportQuery {
  const ReportQuery({this.branchIds, this.period, this.today, this.minDays});

  final List<String>? branchIds;
  final ReportPeriod? period;

  /// The gym's today, for the reports whose figures depend on it.
  final DateTime? today;
  final int? minDays;

  @override
  bool operator ==(Object other) =>
      other is ReportQuery &&
      listEquals(other.branchIds, branchIds) &&
      other.period == period &&
      other.today == today &&
      other.minDays == minDays;

  @override
  int get hashCode => Object.hash(
    branchIds == null ? null : Object.hashAll(branchIds!),
    period,
    today,
    minDays,
  );
}

/// `reportsOverview`, keyed by branches.
final overviewProvider = FutureProvider.autoDispose
    .family<ReportsOverview, ReportQuery>(
      (Ref ref, ReportQuery q) =>
          ref.watch(reportsRepositoryProvider).overview(branchIds: q.branchIds),
    );

typedef RevenueData = ({List<RevenueRow> rows, int previousNet});

final revenueProvider = FutureProvider.autoDispose
    .family<RevenueData, ReportQuery>((Ref ref, ReportQuery q) async {
      final ReportsRepository repo = ref.watch(reportsRepositoryProvider);
      final ReportPeriod period = q.period!;
      final ReportPeriod soFar = period.upTo(q.today!);
      final int days = spanDays(soFar.from, soFar.to);
      final List<List<RevenueRow>> both = await Future.wait(
        <Future<List<RevenueRow>>>[
          repo.revenue(
            branchIds: q.branchIds,
            from: period.from,
            to: period.to,
            groupBy: period.groupBy.name,
          ),
          // The same number of days just before, for the comparison.
          repo.revenue(
            branchIds: q.branchIds,
            from: addDays(period.from, -days),
            to: addDays(period.from, -1),
            groupBy: ReportGroup.month.name,
          ),
        ],
      );
      return (
        rows: both[0],
        previousNet: both[1].fold(0, (int a, RevenueRow r) => a + r.netPaisa),
      );
    });

final movementProvider = FutureProvider.autoDispose
    .family<List<MovementRow>, ReportQuery>(
      (Ref ref, ReportQuery q) => ref
          .watch(reportsRepositoryProvider)
          .movement(
            branchIds: q.branchIds,
            from: q.period!.from,
            to: q.period!.to,
            groupBy: q.period!.groupBy.name,
          ),
    );

typedef AttendanceData = ({List<AttendanceTrendRow> rows, List<Visit> visits});

final attendanceReportProvider = FutureProvider.autoDispose
    .family<AttendanceData, ReportQuery>((Ref ref, ReportQuery q) async {
      final ReportsRepository repo = ref.watch(reportsRepositoryProvider);
      final ReportPeriod period = q.period!;
      final List<Object> both = await Future.wait(<Future<Object>>[
        repo.attendanceTrend(
          branchIds: q.branchIds,
          from: period.from,
          to: period.to,
          groupBy: period.groupBy.name,
        ),
        repo.visits(branchIds: q.branchIds, from: period.from, to: period.to),
      ]);
      return (
        rows: both[0] as List<AttendanceTrendRow>,
        visits: both[1] as List<Visit>,
      );
    });

final planMixProvider = FutureProvider.autoDispose
    .family<List<PlanMixRow>, ReportQuery>(
      (Ref ref, ReportQuery q) =>
          ref.watch(reportsRepositoryProvider).planMix(branchIds: q.branchIds),
    );

final absentProvider = FutureProvider.autoDispose
    .family<List<AbsentRow>, ReportQuery>(
      (Ref ref, ReportQuery q) => ref
          .watch(reportsRepositoryProvider)
          .absent(branchIds: q.branchIds, minDays: q.minDays!),
    );

final trainersProvider = FutureProvider.autoDispose
    .family<List<TrainerRow>, ReportQuery>(
      (Ref ref, ReportQuery q) => ref
          .watch(reportsRepositoryProvider)
          .trainerUtilization(
            branchIds: q.branchIds,
            from: q.period!.from,
            to: q.period!.to,
          ),
    );
