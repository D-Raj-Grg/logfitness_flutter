// The Reports home and each report on a narrow phone: they lay out without
// overflow, say when there is nothing, send the period asked for, and export
// what is on screen.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so the overrides stay
// an untyped literal.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/data/reports/reports_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/reports/absent_report_screen.dart';
import 'package:logfitness_flutter/features/reports/attendance_report_screen.dart';
import 'package:logfitness_flutter/features/reports/movement_screen.dart';
import 'package:logfitness_flutter/features/reports/plans_report_screen.dart';
import 'package:logfitness_flutter/features/reports/report_csv.dart';
import 'package:logfitness_flutter/features/reports/reports_home_screen.dart';
import 'package:logfitness_flutter/features/reports/revenue_screen.dart';
import 'package:logfitness_flutter/features/reports/trainers_report_screen.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

import 'report_fixtures.dart';

class _Reports implements ReportsRepository {
  _Reports({this.empty = false});

  final bool empty;
  final List<(DateTime, DateTime, String)> revenueCalls =
      <(DateTime, DateTime, String)>[];
  int overviewCalls = 0;

  List<T> _rows<T>(List<T> rows) => empty ? <T>[] : rows;

  @override
  Future<ReportsOverview> overview({List<String>? branchIds}) async {
    overviewCalls++;
    return ReportsOverview.fromJson(overviewJson());
  }

  @override
  Future<List<RevenueRow>> revenue({
    required DateTime from,
    required DateTime to,
    required String groupBy,
    List<String>? branchIds,
  }) async {
    revenueCalls.add((from, to, groupBy));
    return _rows(<RevenueRow>[
      revenueRow('2026-12-02', 'cash', gross: 1234567800, refunds: 5000),
    ]);
  }

  @override
  Future<List<MovementRow>> movement({
    required DateTime from,
    required DateTime to,
    required String groupBy,
    List<String>? branchIds,
  }) async => _rows(<MovementRow>[movementRow('2026-12-02', fresh: 2)]);

  @override
  Future<List<AttendanceTrendRow>> attendanceTrend({
    required DateTime from,
    required DateTime to,
    required String groupBy,
    List<String>? branchIds,
  }) async => _rows(<AttendanceTrendRow>[trendRow('2026-12-07', 'Main', 2, 1)]);

  @override
  Future<List<Visit>> visits({
    required DateTime from,
    required DateTime to,
    List<String>? branchIds,
  }) async => _rows(<Visit>[
    for (int h = 0; h < 18; h++)
      visit('a', DateTime.utc(2026, 12, 7, h).toIso8601String(), '2026-12-07'),
  ]);

  @override
  Future<List<PlanMixRow>> planMix({List<String>? branchIds}) async => _rows(
    <PlanMixRow>[planRow('b1', 'Monthly', 'p1', active: 3, value: 300000)],
  );

  @override
  Future<List<AbsentRow>> absent({
    required int minDays,
    List<String>? branchIds,
  }) async => _rows(<AbsentRow>[
    absentRow('14-29 days', due: 50000),
    absentRow('60+ days'),
  ]);

  @override
  Future<List<TrainerRow>> trainerUtilization({
    required DateTime from,
    required DateTime to,
    List<String>? branchIds,
  }) async => _rows(<TrainerRow>[
    trainerRow('t1', 'Asha', classHours: 2, filled: 5, seats: 10),
  ]);

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _Branches implements BranchesRepository {
  @override
  Future<List<Branch>> listBranches() async => const <Branch>[];

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

const AppClaims _claims = AppClaims(
  orgId: 'org-1',
  staffId: 'staff-1',
  staffRole: StaffRole.manager,
  branchIds: <String>['b1'],
);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Widget screen,
  _Reports repo, {
  List<String>? shared,
}) async {
  tester.view.physicalSize = const Size(320, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reportsRepositoryProvider.overrideWithValue(repo),
        branchesRepositoryProvider.overrideWithValue(_Branches()),
        claimsProvider.overrideWithValue(_claims),
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(_claims)),
        ),
        csvSharerProvider.overrideWithValue((name, content, origin) async {
          shared?.addAll(<String>[name, content]);
        }),
      ],
      child: MaterialApp(theme: appLightTheme, home: screen),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}

/// Scrolls the whole screen, so every lazily built row gets laid out.
Future<void> _toEnd(WidgetTester tester) async {
  for (int i = 0; i < 12; i++) {
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  final Map<String, Widget> screens = <String, Widget>{
    'revenue': const RevenueReportScreen(),
    'movement': const MovementReportScreen(),
    'attendance': const AttendanceReportScreen(),
    'plans': const PlansReportScreen(),
    'absent': const AbsentReportScreen(),
    'trainers': const TrainersReportScreen(),
  };

  for (final MapEntry<String, Widget> entry in screens.entries) {
    testWidgets('${entry.key} fits 320 px and exports CSV', (tester) async {
      final List<String> shared = <String>[];
      await _pump(tester, entry.value, _Reports(), shared: shared);
      await _toEnd(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey<String>('report-csv')));
      await tester.pumpAndSettle();
      expect(shared.first, startsWith('${entry.key}-all-'));
      expect(shared.last, contains('\r\n'));
    });

    testWidgets('${entry.key} says when there is nothing', (tester) async {
      await _pump(tester, entry.value, _Reports(empty: true));
      expect(find.byKey(const Key('async-empty')), findsOneWidget);
    });
  }

  testWidgets('revenue asks for the period and the days before it', (
    tester,
  ) async {
    final _Reports repo = _Reports();
    await _pump(tester, const RevenueReportScreen(), repo);
    final DateTime today = todayInOrgTimezone();
    expect(repo.revenueCalls, <(DateTime, DateTime, String)>[
      (addDays(today, -29), today, 'day'),
      (addDays(today, -59), addDays(today, -30), 'month'),
    ]);

    await tester.tap(find.byKey(const ValueKey<String>('period-last7')));
    await tester.pumpAndSettle();
    expect(repo.revenueCalls[2], (addDays(today, -6), today, 'day'));
    expect(repo.revenueCalls[3], (
      addDays(today, -13),
      addDays(today, -7),
      'month',
    ));
  });

  testWidgets('absent band tiles filter the list and the export', (
    tester,
  ) async {
    final List<String> shared = <String>[];
    await _pump(tester, const AbsentReportScreen(), _Reports(), shared: shared);
    await tester.tap(
      find.byKey(const ValueKey<String>('absent-band-60+ days')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('report-csv')));
    await tester.pumpAndSettle();
    expect('\r\n'.allMatches(shared.last), hasLength(1));
  });

  testWidgets('the home waits to be looked at, then shows every report', (
    tester,
  ) async {
    final _Reports repo = _Reports();
    final ProviderContainer container = await _pump(
      tester,
      const ReportsHomeScreen(),
      repo,
    );
    // Not the active destination yet: no overview read.
    expect(repo.overviewCalls, 0);
    container.read(activeStaffDestinationProvider.notifier).select('reports');
    await tester.pumpAndSettle();
    expect(repo.overviewCalls, 1);
    for (final String title in <String>[
      'Absent members',
      'Daily collection',
      'Arrears',
      'Revenue',
      'Membership movement',
      'Attendance',
      'Trainer utilization',
      'Plan mix',
    ]) {
      expect(find.byKey(ValueKey<String>('report-$title')), findsOneWidget);
    }
    await _toEnd(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Walk-ins to members'), findsOneWidget);
  });
}
