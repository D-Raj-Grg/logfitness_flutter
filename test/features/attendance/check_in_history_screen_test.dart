// Check-in's History tab, checked where a day or a count can mislead the desk: which days
// it asks for, what it says the total is, and that the next page continues
// from the last row rather than from an offset.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal spread into `overrides:` (TASKS.md,
// Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/attendance/attendance_repository.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/features/attendance/check_in_history_screen.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

AttendanceDetail _visit(
  int n, {
  String name = 'Anjali Shrestha',
  AttendanceMethod method = AttendanceMethod.manual,
  String? by = 'Sita Gurung',
  String? device,
  bool isOverride = false,
  int duePaisa = 0,
  DateTime? out,
  DateTime? at,
}) => AttendanceDetail(
  id: 'a-$n',
  memberId: 'm-$n',
  orgId: 'org-1',
  branchId: 'branch-1',
  branchName: 'Thamel',
  memberCode: 'M-000$n',
  fullName: name,
  attendedOn: DateTime.utc(2026, 12, 10),
  // 05:00 UTC is 10:45 in Kathmandu.
  checkedInAt:
      at ?? DateTime.utc(2026, 12, 10, 5).subtract(Duration(minutes: n)),
  checkedOutAt: out,
  checkedInByName: by,
  deviceName: device,
  method: method,
  isOverride: isOverride,
  overrideReason: isOverride ? 'Manager waved through' : null,
  duePaisaAtCheckin: duePaisa,
);

class _Call {
  _Call({this.on, this.to, this.branchIds, this.after});
  final DateTime? on;
  final DateTime? to;
  final List<String>? branchIds;
  final String? after;
}

class _FakeAttendanceRepository implements AttendanceRepository {
  _FakeAttendanceRepository({
    this.rows = const <AttendanceDetail>[],
    this.error,
  });

  final List<AttendanceDetail> rows;
  final Object? error;
  final List<_Call> calls = <_Call>[];

  @override
  Future<AttendanceLogResult> listAttendance({
    String? memberId,
    String? branchId,
    List<String>? branchIds,
    DateTime? on,
    DateTime? to,
    AttendanceCursor? after,
    int pageSize = 50,
  }) async {
    calls.add(_Call(on: on, to: to, branchIds: branchIds, after: after?.id));
    final Object? failure = error;
    if (failure != null) {
      throw failure;
    }
    final int start = after == null
        ? 0
        : rows.indexWhere((AttendanceDetail r) => r.id == after.id) + 1;
    final List<AttendanceDetail> rest = rows.skip(start).toList();
    final bool hasMore = rest.length > pageSize;
    return AttendanceLogResult(
      rows: hasMore ? rest.sublist(0, pageSize) : rest,
      total: after == null ? rows.length : null,
      hasMore: hasMore,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeBranchesRepository implements BranchesRepository {
  @override
  Future<List<Branch>> listBranches() async => const <Branch>[];

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester,
  _FakeAttendanceRepository repo, {
  StaffRole role = StaffRole.frontDesk,
  List<String> branchIds = const <String>['branch-1'],
  bool trackCheckOut = false,
}) async {
  final AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: role,
    branchIds: branchIds,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        attendanceRepositoryProvider.overrideWithValue(repo),
        branchesRepositoryProvider.overrideWithValue(_FakeBranchesRepository()),
        claimsProvider.overrideWithValue(claims),
        trackCheckOutProvider.overrideWith((ref) async => trackCheckOut),
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
      ],
      child: const MaterialApp(home: CheckInHistoryScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens on the org\'s today, as one day', (tester) async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository(
      rows: <AttendanceDetail>[_visit(1)],
    );
    await _pump(tester, repo);

    // Never the phone's date: `todayInOrgTimezone()` is the gym's.
    expect(repo.calls.single.on, todayInOrgTimezone());
    expect(repo.calls.single.to, isNull);
    expect(repo.calls.single.after, isNull);
    // One day: the heading is that date, and From and To both read it.
    final String today = formatPlainDate(todayInOrgTimezone());
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('check-in-history-title')),
          )
          .data,
      today,
    );
    for (final String end in <String>['from', 'to']) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey<String>('check-in-history-$end')),
          matching: find.text(today),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('names who came, when, how, and who let them in', (tester) async {
    await _pump(
      tester,
      _FakeAttendanceRepository(
        rows: <AttendanceDetail>[
          _visit(1),
          _visit(
            2,
            name: 'Bikash Rai',
            method: AttendanceMethod.card,
            by: null,
            device: 'Main door',
          ),
        ],
      ),
    );

    expect(find.text('Anjali Shrestha'), findsOneWidget);
    expect(find.text('M-0001'), findsOneWidget);
    // 04:59 UTC is 10:44 in Kathmandu: the org's wall clock, not the phone's.
    expect(find.text('10:44'), findsOneWidget);
    expect(find.text('Front desk · Sita Gurung'), findsOneWidget);
    // A card tap has no person behind it, so it names the reader.
    expect(find.text('Card · Main door'), findsOneWidget);
  });

  testWidgets('the count is the true total, not the rows on screen', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeAttendanceRepository(
        rows: <AttendanceDetail>[for (int n = 1; n <= 60; n++) _visit(n)],
      ),
    );

    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('check-in-history-checkins')),
          )
          .data,
      '60',
    );
    // More to read, so "different members" is only a floor and says so.
    expect(find.text('Different members so far'), findsOneWidget);
    // The foot of the list, once scrolled to.
    await tester.scrollUntilVisible(
      find.text('Showing 50 of 60 check-ins'),
      400,
    );
  });

  testWidgets('Show more continues after the last row read', (tester) async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository(
      rows: <AttendanceDetail>[for (int n = 1; n <= 60; n++) _visit(n)],
    );
    await _pump(tester, repo);

    final Finder more = find.byKey(
      const ValueKey<String>('attendance-load-more'),
    );
    await tester.scrollUntilVisible(more, 400);
    await tester.tap(more);
    await tester.pumpAndSettle();

    expect(repo.calls.map((_Call c) => c.after), <String?>[null, 'a-50']);
    await tester.scrollUntilVisible(
      find.text('Showing 60 of 60 check-ins'),
      400,
    );
    expect(more, findsNothing);
    // Every row read, so the count of people is no longer a floor.
    await tester.scrollUntilVisible(find.text('Different members'), -400);
    expect(find.text('Different members'), findsOneWidget);
  });

  testWidgets('Last 7 days asks for today-6 .. today, the org\'s today', (
    tester,
  ) async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository(
      rows: <AttendanceDetail>[_visit(1)],
    );
    await _pump(tester, repo);

    await tester.tap(
      find.byKey(const ValueKey<String>('check-in-history-chip-last7')),
    );
    await tester.pumpAndSettle();

    final DateTime today = todayInOrgTimezone();
    expect(repo.calls.last.on, addDays(today, -6));
    expect(repo.calls.last.to, today);
    // A list across days needs the date beside the time.
    expect(find.text(formatDate(_visit(1).checkedInAt!)), findsWidgets);
  });

  testWidgets('Yesterday is one day, not a range', (tester) async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository();
    await _pump(tester, repo);

    await tester.tap(
      find.byKey(const ValueKey<String>('check-in-history-chip-yesterday')),
    );
    await tester.pumpAndSettle();

    expect(repo.calls.last.on, addDays(todayInOrgTimezone(), -1));
    expect(repo.calls.last.to, isNull);
    expect(
      find.text(
        'Nobody checked in on '
        '${formatPlainDate(addDays(todayInOrgTimezone(), -1))}.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an empty window says nobody came, in the console\'s words', (
    tester,
  ) async {
    await _pump(tester, _FakeAttendanceRepository());

    expect(
      find.text(
        'Nobody checked in on ${formatPlainDate(todayInOrgTimezone())}.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an override and money owed at the door are both on the row', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeAttendanceRepository(
        rows: <AttendanceDetail>[_visit(1, isOverride: true, duePaisa: 150000)],
      ),
    );

    expect(find.text('Override — Manager waved through'), findsOneWidget);
    expect(find.text('Dues then'), findsOneWidget);
    // Integer paisa, converted once at the render boundary.
    expect(find.text('NPR 1,500'), findsOneWidget);
  });

  testWidgets('nothing owed shows no dues column', (tester) async {
    await _pump(
      tester,
      _FakeAttendanceRepository(rows: <AttendanceDetail>[_visit(1)]),
    );

    expect(find.text('Dues then'), findsNothing);
  });

  testWidgets('a check-out time shows when the gym records it', (tester) async {
    await _pump(
      tester,
      _FakeAttendanceRepository(
        rows: <AttendanceDetail>[
          _visit(1, out: DateTime.utc(2026, 12, 10, 6, 30)),
        ],
      ),
      trackCheckOut: true,
    );

    // 06:30 UTC is 12:15 in Kathmandu.
    expect(find.textContaining('Out 12:15'), findsOneWidget);
  });

  testWidgets('no check-out time when the gym does not record check-out', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeAttendanceRepository(
        rows: <AttendanceDetail>[
          _visit(1, out: DateTime.utc(2026, 12, 10, 6, 30)),
        ],
      ),
    );

    expect(find.textContaining('Out 12:15'), findsNothing);
  });

  testWidgets('a single-branch desk is not told which branch', (tester) async {
    await _pump(
      tester,
      _FakeAttendanceRepository(rows: <AttendanceDetail>[_visit(1)]),
    );
    expect(find.textContaining('Thamel'), findsNothing);
  });

  testWidgets(
    'a caller covering several branches sees which one each visit was at',
    (tester) async {
      await _pump(
        tester,
        _FakeAttendanceRepository(rows: <AttendanceDetail>[_visit(1)]),
        role: StaffRole.manager,
        branchIds: const <String>['branch-1', 'branch-2'],
      );

      expect(find.textContaining('Thamel'), findsOneWidget);
    },
  );

  testWidgets('the shell\'s branch scope is passed on as a filter', (
    tester,
  ) async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository();
    await _pump(
      tester,
      repo,
      role: StaffRole.manager,
      branchIds: const <String>['branch-1', 'branch-2'],
    );

    expect(repo.calls.single.branchIds, <String>['branch-1', 'branch-2']);
  });

  testWidgets('a refusal reaches the screen as a refusal', (tester) async {
    await _pump(
      tester,
      _FakeAttendanceRepository(
        error: const AppFailure(
          FailureKind.refused,
          'You are not allowed to see that branch.',
        ),
      ),
    );

    expect(
      find.text('You are not allowed to see that branch.'),
      findsOneWidget,
    );
  });
}
