// The check-in screen, with and without check-out. A gym that records it sees
// "In the gym now" with a Check out on every row; a gym that does not has no
// roster to read and nothing to close. Both see today's check-ins.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/attendance/attendance_repository.dart';
import 'package:logfitness_flutter/data/attendance/attendance_rpc_results.dart';
import 'package:logfitness_flutter/data/attendance/in_gym_row.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/attendance/check_in_screen.dart';
import 'package:logfitness_flutter/features/attendance/in_gym_now_section.dart';
import 'package:logfitness_flutter/features/attendance/today_check_ins.dart';
import 'package:logfitness_flutter/features/attendance/in_gym_controller.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

InGymRow _person(
  String attendanceId, {
  String name = 'Anjali Shrestha',
  String memberCode = 'M-0042',
  int minutesIn = 75,
  int duePaisa = 0,
}) => InGymRow(
  attendanceId: attendanceId,
  memberId: 'm-$attendanceId',
  memberCode: memberCode,
  fullName: name,
  // 00:45 UTC is 06:30 in Kathmandu.
  checkedInAt: DateTime.utc(2026, 9, 9, 0, 45),
  minutesIn: minutesIn,
  duePaisa: duePaisa,
);

class _FakeAttendanceRepository implements AttendanceRepository {
  _FakeAttendanceRepository(this.roster);

  List<InGymRow> roster;
  int inGymCalls = 0;
  final List<String> checkedOut = <String>[];
  CheckOutResult result = const CheckOutResult(ok: true);
  Object? error;
  Object? rosterError;

  /// Whether a check-out takes the person off the roster, as the server does.
  bool removesFromRoster = true;

  /// Today's log.
  List<AttendanceDetail> visits = <AttendanceDetail>[];

  @override
  Future<AttendanceLogResult> listAttendance({
    String? memberId,
    String? branchId,
    List<String>? branchIds,
    DateTime? on,
    DateTime? to,
    AttendanceCursor? after,
    int pageSize = 50,
  }) async =>
      AttendanceLogResult(rows: visits, total: visits.length, hasMore: false);

  @override
  Future<List<InGymRow>> inGymNow({List<String>? branchIds}) async {
    inGymCalls++;
    if (rosterError != null) {
      throw rosterError!;
    }
    return List<InGymRow>.of(roster);
  }

  @override
  Future<CheckOutResult> checkOutMember(String attendanceId) async {
    if (error != null) {
      throw error!;
    }
    checkedOut.add(attendanceId);
    if (removesFromRoster) {
      roster = roster
          .where((InGymRow r) => r.attendanceId != attendanceId)
          .toList();
    }
    return result;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeOrgsRepository implements OrgsRepository {
  _FakeOrgsRepository(this.trackCheckOut);

  final bool trackCheckOut;

  @override
  Future<bool> getTrackCheckOut(String orgId) async => trackCheckOut;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester, {
  required bool trackCheckOut,
  required _FakeAttendanceRepository attendance,
}) async {
  const AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: StaffRole.frontDesk,
    branchIds: <String>['branch-1'],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        attendanceRepositoryProvider.overrideWithValue(attendance),
        orgsRepositoryProvider.overrideWithValue(
          _FakeOrgsRepository(trackCheckOut),
        ),
        claimsProvider.overrideWithValue(claims),
        principalProvider.overrideWithValue(
          const AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
        branchScopeProvider.overrideWithValue(
          const BranchScope(
            options: <String>['branch-1'],
            selectedBranchId: null,
            isOrgWide: false,
          ),
        ),
      ],
      child: const MaterialApp(home: CheckInScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('a gym that records check-out', () {
    testWidgets('lists who is in, newest first, with a Check out on each', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance =
          _FakeAttendanceRepository(<InGymRow>[
            _person(
              'a-2',
              name: 'Bikash Gurung',
              memberCode: 'M-0099',
              minutesIn: 20,
            ),
            _person('a-1'),
          ]);
      await _pump(tester, trackCheckOut: true, attendance: attendance);

      expect(find.text('In the gym now'), findsOneWidget);
      expect(find.text('Not yet checked out'), findsOneWidget);
      expect(find.text('Anjali Shrestha'), findsOneWidget);
      expect(find.text('Bikash Gurung'), findsOneWidget);
      // The console's line: code, how long, since when (the gym's own clock).
      expect(
        find.text('M-0042 · in for 1 hr 15 min · since 06:30'),
        findsOneWidget,
      );
      expect(find.text('M-0099 · in for 20 min · since 06:30'), findsOneWidget);
      expect(find.byKey(checkOutButtonKey('a-1')), findsOneWidget);
      expect(find.byKey(checkOutButtonKey('a-2')), findsOneWidget);
      expect(find.text('Check out'), findsNWidgets(2));
      // Newest arrival first, exactly as the server ordered them.
      expect(
        tester.getTopLeft(find.text('Bikash Gurung')).dy,
        lessThan(tester.getTopLeft(find.text('Anjali Shrestha')).dy),
      );
    });

    testWidgets('says what someone owed when they walked in', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance = _FakeAttendanceRepository(
        <InGymRow>[
          _person('a-1', duePaisa: 150000),
          _person('a-2', name: 'Sita'),
        ],
      );
      await _pump(tester, trackCheckOut: true, attendance: attendance);

      expect(find.text('NPR 1,500 due'), findsOneWidget);
    });

    testWidgets('an empty gym says so, in the console\'s words', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance = _FakeAttendanceRepository(
        <InGymRow>[],
      );
      await _pump(tester, trackCheckOut: true, attendance: attendance);

      expect(find.byKey(inGymNowEmptyKey), findsOneWidget);
      expect(find.text('Nobody is in the gym'), findsOneWidget);
      expect(
        find.text(
          'Check someone in and they will appear here until they leave.',
        ),
        findsOneWidget,
      );
      expect(find.text('Check out'), findsNothing);
    });

    testWidgets('Check out closes the visit and the person leaves the list', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance = _FakeAttendanceRepository(
        <InGymRow>[_person('a-1'), _person('a-2', name: 'Bikash Gurung')],
      );
      await _pump(tester, trackCheckOut: true, attendance: attendance);
      final int readsBefore = attendance.inGymCalls;

      await tester.tap(find.byKey(checkOutButtonKey('a-1')));
      await tester.pumpAndSettle();

      expect(attendance.checkedOut, <String>['a-1']);
      // Re-read, so the roster is the server's and not a guess.
      expect(attendance.inGymCalls, greaterThan(readsBefore));
      expect(find.text('Anjali Shrestha'), findsNothing);
      expect(find.text('Bikash Gurung'), findsOneWidget);
    });

    testWidgets('a visit already closed elsewhere is said, under that row', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance =
          _FakeAttendanceRepository(<InGymRow>[_person('a-1')])
            ..result = const CheckOutResult(
              ok: false,
              reason: 'already_checked_out',
            )
            ..removesFromRoster = false;
      await _pump(tester, trackCheckOut: true, attendance: attendance);

      await tester.tap(find.byKey(checkOutButtonKey('a-1')));
      await tester.pumpAndSettle();

      expect(find.text('They were already checked out.'), findsOneWidget);
    });

    testWidgets('a row that has left does not hand its message to the next', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance =
          _FakeAttendanceRepository(<InGymRow>[
              _person('a-1'),
              _person('a-2', name: 'Bikash Gurung'),
            ])
            ..result = const CheckOutResult(
              ok: false,
              reason: 'already_checked_out',
            );
      await _pump(tester, trackCheckOut: true, attendance: attendance);

      // The server had already closed a-1; the re-read no longer lists them.
      await tester.tap(find.byKey(checkOutButtonKey('a-1')));
      await tester.pumpAndSettle();

      expect(find.text('Anjali Shrestha'), findsNothing);
      expect(find.text('Bikash Gurung'), findsOneWidget);
      expect(find.text('They were already checked out.'), findsNothing);
    });

    testWidgets('a failed re-read takes the old count away', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance = _FakeAttendanceRepository(
        <InGymRow>[_person('a-1'), _person('a-2', name: 'Bikash Gurung')],
      );
      await _pump(tester, trackCheckOut: true, attendance: attendance);
      final Finder count = find.descendant(
        of: find.byKey(inGymNowKey),
        matching: find.text('2'),
      );
      expect(count, findsOneWidget);

      attendance.rosterError = const PostgrestException(
        message: 'permission denied',
        code: '42501',
      );
      ProviderScope.containerOf(
        tester.element(find.byKey(inGymNowKey)),
      ).invalidate(inGymNowProvider);
      await tester.pumpAndSettle();

      expect(find.textContaining('refused'), findsWidgets);
      expect(count, findsNothing);
    });

    testWidgets('a refusal is shown under the row it belongs to', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance =
          _FakeAttendanceRepository(<InGymRow>[
              _person('a-1'),
              _person('a-2', name: 'Bikash Gurung'),
            ])
            ..error = const PostgrestException(
              message: 'permission denied',
              code: '42501',
            );
      await _pump(tester, trackCheckOut: true, attendance: attendance);

      await tester.tap(find.byKey(checkOutButtonKey('a-1')));
      await tester.pumpAndSettle();

      // Nothing was saved, nobody left, and the message is not swallowed.
      expect(attendance.checkedOut, isEmpty);
      expect(find.textContaining('refused'), findsOneWidget);
      expect(find.text('Anjali Shrestha'), findsOneWidget);
      expect(find.byKey(checkOutButtonKey('a-1')), findsOneWidget);
    });
  });

  group('a gym that does not', () {
    testWidgets('has no roster, no Check out, and is never asked for one', (
      WidgetTester tester,
    ) async {
      // Even if the database holds open visits (it will: nothing ever closes
      // them), the desk is not shown a list that only ever grows.
      final _FakeAttendanceRepository attendance = _FakeAttendanceRepository(
        <InGymRow>[_person('a-1'), _person('a-2', name: 'Bikash Gurung')],
      );
      await _pump(tester, trackCheckOut: false, attendance: attendance);

      expect(find.byKey(inGymNowKey), findsNothing);
      expect(find.text('In the gym now'), findsNothing);
      expect(find.text('Not yet checked out'), findsNothing);
      expect(find.text('Check out'), findsNothing);
      expect(find.text('Anjali Shrestha'), findsNothing);
      expect(attendance.inGymCalls, 0);
      // Nobody in today's log either.
      expect(find.text(kNobodyTodayMessage), findsOneWidget);
    });

    testWidgets('lists today\'s check-ins, door taps included', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance =
          _FakeAttendanceRepository(<InGymRow>[])
            ..visits = <AttendanceDetail>[
              AttendanceDetail(
                id: 'a-1',
                memberId: 'm-1',
                orgId: 'org-1',
                fullName: 'Anjali Shrestha',
                checkedInAt: DateTime.utc(2026, 12, 10, 0, 45),
                method: AttendanceMethod.card,
                deviceName: 'Main door',
                membershipStatusAtCheckin: MembershipStatus.expired,
              ),
            ];
      await _pump(tester, trackCheckOut: false, attendance: attendance);

      expect(find.text('1 came today'), findsOneWidget);
      expect(find.text('Anjali Shrestha'), findsOneWidget);
      expect(find.text('06:30'), findsOneWidget);
      expect(find.text('Card · Main door'), findsOneWidget);
      expect(find.text('Membership expired'), findsOneWidget);
    });
  });
}
