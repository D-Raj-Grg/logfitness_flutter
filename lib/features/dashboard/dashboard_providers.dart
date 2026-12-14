// One provider per read, so one that fails does not take the others with it.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/dashboard/dashboard_models.dart';
import 'package:logfitness_flutter/data/dashboard/dashboard_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// What the console's dashboard shows this person. Each flag is the app
/// capability carrying the same permission key the console checks. UX only.
class DashboardAccess {
  const DashboardAccess({
    this.members = false,
    this.reports = false,
    this.visitors = false,
    this.payments = false,
    this.checkIns = false,
    this.compact = false,
  });

  /// `members.view`.
  final bool members;

  /// `reports.view`: money trends, renewal values, latest activity.
  final bool reports;

  /// `visitors.view`.
  final bool visitors;

  /// `payments.view`.
  final bool payments;

  /// `checkin.view`.
  final bool checkIns;

  /// A trainer: members and expiries only, and no money anywhere.
  final bool compact;
}

final dashboardAccessProvider = Provider<DashboardAccess>((ref) {
  final Set<StaffCapability> can = ref.watch(staffCapabilitiesProvider);
  return DashboardAccess(
    members: can.contains(StaffCapability.lookUpMember),
    reports: can.contains(StaffCapability.viewBranchReports),
    visitors: can.contains(StaffCapability.walkInSignup),
    payments: can.contains(StaffCapability.viewTodaysCollection),
    checkIns: can.contains(StaffCapability.viewCheckIns),
    // The console's one base-role test on this page (`page.tsx`).
    compact: ref.watch(staffRoleProvider) == StaffRole.trainer,
  );
});

/// The branch filter as a value that only changes when the ids do, so the
/// branch list arriving does not re-run every read.
final _branchKeyProvider = Provider<String?>(
  (ref) => ref.watch(
    branchScopeProvider.select(
      (BranchScope s) => s.effectiveBranchIds?.join(','),
    ),
  ),
);

List<String>? _branches(Ref ref) {
  final String? key = ref.watch(_branchKeyProvider);
  if (key == null) return null;
  return key.isEmpty ? const <String>[] : key.split(',');
}

final dashboardSnapshotProvider = FutureProvider.autoDispose<Snapshot>(
  (ref) => ref.watch(dashboardRepositoryProvider).snapshot(_branches(ref)),
);

final dashboardTodayProvider = FutureProvider.autoDispose<DashboardToday?>(
  (ref) => ref.watch(dashboardRepositoryProvider).today(_branches(ref)),
);

final dashboardOverviewProvider = FutureProvider.autoDispose<ReportsOverview?>(
  (ref) => ref.watch(dashboardRepositoryProvider).overview(_branches(ref)),
);

final dashboardActivityProvider =
    FutureProvider.autoDispose<List<ActivityEntry>>(
      (ref) =>
          ref.watch(dashboardRepositoryProvider).latestActivity(_branches(ref)),
    );
