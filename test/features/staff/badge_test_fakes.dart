// Fakes behind the side menu's two badge counts (Requests, Visitors), shared
// by `staff_badge_refresh_test.dart` and `staff_shell_test.dart`. Not a test
// file itself (no `_test` suffix), so the runner does not load it alone.
//
// `Override` is not exported by flutter_riverpod 3.1.0, hence the untyped
// overrides list.
import 'package:logfitness_flutter/data/requests/pin_reset_requests_repository.dart';
import 'package:logfitness_flutter/data/requests/renewal_requests_repository.dart';
import 'package:logfitness_flutter/data/visitors/visitors_repository.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

/// Counts how often each badge count is read.
class BadgeReads {
  int renewals = 0;
  int pins = 0;
  int visitors = 0;
}

class FakeRenewalCounts implements RenewalRequestsRepository {
  FakeRenewalCounts(this.reads);
  final BadgeReads reads;

  @override
  Future<int> countPendingRenewalRequests({List<String>? branchIds}) async {
    reads.renewals++;
    return 2;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class FakePinCounts implements PinResetRequestsRepository {
  FakePinCounts(this.reads);
  final BadgeReads reads;

  @override
  Future<int> countPendingPinResetRequests({List<String>? branchIds}) async {
    reads.pins++;
    return 1;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class FakeVisitorCounts implements VisitorsRepository {
  FakeVisitorCounts(this.reads);
  final BadgeReads reads;

  @override
  Future<int> countNewAppBookings([List<String>? branchIds]) async {
    reads.visitors++;
    return 4;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// The overrides that make both badges readable without Supabase.
List<dynamic> badgeOverrides(BadgeReads reads) => [
  renewalRequestsRepositoryProvider.overrideWithValue(FakeRenewalCounts(reads)),
  pinResetRequestsRepositoryProvider.overrideWithValue(FakePinCounts(reads)),
  visitorsRepositoryProvider.overrideWithValue(FakeVisitorCounts(reads)),
  branchScopeProvider.overrideWithValue(
    const BranchScope(
      options: <String>['branch-1'],
      selectedBranchId: null,
      isOrgWide: false,
    ),
  ),
];
