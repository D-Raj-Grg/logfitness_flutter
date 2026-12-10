import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:logfitness_flutter/data/dashboard/dashboard_models.dart';
import 'package:logfitness_flutter/data/dashboard/dashboard_repository.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_request.dart';
import 'package:logfitness_flutter/data/requests/renewal_request.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/dashboard/dashboard_providers.dart';
import 'package:logfitness_flutter/features/dashboard/dashboard_screen.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

class _Repository implements DashboardRepository {
  _Repository({this.overviewFails = false});

  final bool overviewFails;

  @override
  Future<Snapshot> snapshot(List<String>? branchIds) async =>
      const Snapshot(<SnapshotRow>[
        SnapshotRow(
          activeMembers: 40,
          collectedTodayPaisa: 125000,
          checkInsToday: 17,
          expiring7d: 3,
        ),
        SnapshotRow(branchId: 'a', branchName: 'Itahari'),
        SnapshotRow(branchId: 'b', branchName: 'Dharan'),
      ]);

  @override
  Future<DashboardToday?> today(List<String>? branchIds) async =>
      DashboardToday.fromJson(<String, dynamic>{
        'today': '2026-12-11',
        'check_ins': 17,
        'usual_by_now': 12,
        'usual_day': 30,
        'hours': <Map<String, dynamic>>[
          <String, dynamic>{'hour': 6, 'today': 17, 'usual': 9.5},
        ],
        'month': <Map<String, dynamic>>[
          <String, dynamic>{'day': 1, 'this_paisa': 900, 'last_paisa': 800},
        ],
      });

  @override
  Future<ReportsOverview?> overview(List<String>? branchIds) async {
    if (overviewFails) {
      throw const AppFailure(FailureKind.unknown, 'Overview broke.');
    }
    return ReportsOverview(
      today: DateTime.utc(2026, 12, 11),
      duesCount: 2,
      duesPaisa: 5000,
    );
  }

  @override
  Future<List<ActivityEntry>> latestActivity(List<String>? branchIds) async =>
      const <ActivityEntry>[];
}

class _Active extends ActiveStaffDestination {
  @override
  String build() => dashboardDestinationId;
}

Future<void> _pump(
  WidgetTester tester,
  DashboardAccess access, {
  _Repository? repository,
}) async {
  tester.view.physicalSize = const Size(360, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        dashboardRepositoryProvider.overrideWithValue(
          repository ?? _Repository(),
        ),
        dashboardAccessProvider.overrideWithValue(access),
        branchScopeProvider.overrideWithValue(
          const BranchScope(
            options: <String>['a', 'b'],
            selectedBranchId: null,
            isOrgWide: true,
          ),
        ),
        pendingRenewalRequestsProvider.overrideWith(
          (ref) => const <PendingRenewalRequest>[],
        ),
        pendingPinResetRequestsProvider.overrideWith(
          (ref) => const <PendingPinResetRequest>[],
        ),
        activeStaffDestinationProvider.overrideWith(_Active.new),
      ],
      child: const MaterialApp(home: DashboardScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

const DashboardAccess _owner = DashboardAccess(
  members: true,
  reports: true,
  visitors: true,
  payments: true,
  checkIns: true,
);

void main() {
  testWidgets('an owner sees money, trends and branches', (tester) async {
    await _pump(tester, _owner);

    expect(find.text('NPR 1,250'), findsOneWidget);
    expect(find.text('NPR 50'), findsOneWidget);
    expect(find.text('Money this month'), findsOneWidget);
    expect(find.text('Check-ins by hour'), findsOneWidget);
    expect(find.text('Branches'), findsOneWidget);
    expect(find.text('Latest activity'), findsOneWidget);
    expect(find.text('Nothing to do right now.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a trainer sees members and expiries, and no money', (
    tester,
  ) async {
    await _pump(
      tester,
      const DashboardAccess(visitors: true, checkIns: true, compact: true),
    );

    expect(find.text('Active members'), findsOneWidget);
    expect(find.text('Expiring in 7 days'), findsOneWidget);
    expect(find.textContaining('NPR'), findsNothing);
    expect(find.text('Branches'), findsNothing);
    expect(find.text('Latest activity'), findsNothing);
  });

  testWidgets('a failed read does not blank the others', (tester) async {
    await _pump(tester, _owner, repository: _Repository(overviewFails: true));

    expect(find.byKey(failureViewKey), findsOneWidget);
    expect(find.text('NPR 1,250'), findsOneWidget);
    expect(find.text('17'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Money this month'), findsOneWidget);
  });
}
