// "In the gym now" and Check out: the roster is only asked for when the gym
// records check-out, a check-out re-reads it, and a visit someone else already
// closed is told so rather than thrown at the desk.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/attendance/attendance_repository.dart';
import 'package:logfitness_flutter/data/attendance/attendance_rpc_results.dart';
import 'package:logfitness_flutter/data/attendance/in_gym_row.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/attendance/attendance_log_controller.dart';
import 'package:logfitness_flutter/features/attendance/check_in_controller.dart';
import 'package:logfitness_flutter/features/attendance/in_gym_controller.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

InGymRow _person(String attendanceId, {String memberId = 'm-1'}) => InGymRow(
  attendanceId: attendanceId,
  memberId: memberId,
  fullName: 'Anjali Shrestha',
  checkedInAt: DateTime.utc(2026, 9, 9, 0, 45),
  minutesIn: 75,
);

class _FakeAttendanceRepository implements AttendanceRepository {
  List<InGymRow> roster = <InGymRow>[_person('a-1')];
  int inGymCalls = 0;
  List<String>? lastBranchIds;
  final List<String> checkedOut = <String>[];
  int memberVisitReads = 0;
  CheckOutResult checkOutResult = const CheckOutResult(ok: true);
  Object? checkOutError;

  /// Runs when a check-out lands, so a test can move the "server" on.
  void Function(String attendanceId)? onCheckOut;

  @override
  Future<List<InGymRow>> inGymNow({List<String>? branchIds}) async {
    inGymCalls++;
    lastBranchIds = branchIds;
    return roster;
  }

  @override
  Future<CheckOutResult> checkOutMember(String attendanceId) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (checkOutError != null) {
      throw checkOutError!;
    }
    checkedOut.add(attendanceId);
    onCheckOut?.call(attendanceId);
    return checkOutResult;
  }

  @override
  Future<CheckInResult> checkInMember({
    required String memberId,
    required String branchId,
    AttendanceMethod method = AttendanceMethod.manual,
    bool override = false,
    String? overrideReason,
    String? notes,
  }) async => const CheckInResult(
    ok: true,
    banner: CheckInBanner.active,
    member: CheckInMemberSummary(id: 'm-1', fullName: 'Anjali Shrestha'),
  );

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
    memberVisitReads++;
    return const AttendanceLogResult(
      rows: <AttendanceDetail>[],
      total: 0,
      hasMore: false,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeOrgsRepository implements OrgsRepository {
  _FakeOrgsRepository(this.trackCheckOut);

  bool trackCheckOut;

  @override
  Future<bool> getTrackCheckOut(String orgId) async => trackCheckOut;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

void main() {
  late _FakeAttendanceRepository attendance;
  late _FakeOrgsRepository orgs;
  late ProviderContainer container;

  ProviderContainer build({bool trackCheckOut = true, String? selectedBranch}) {
    attendance = _FakeAttendanceRepository();
    orgs = _FakeOrgsRepository(trackCheckOut);
    const AppClaims claims = AppClaims(
      orgId: 'org-1',
      staffId: 'staff-1',
      staffRole: StaffRole.frontDesk,
      branchIds: <String>['branch-1', 'branch-2'],
    );
    final ProviderContainer c = ProviderContainer(
      overrides: [
        attendanceRepositoryProvider.overrideWithValue(attendance),
        orgsRepositoryProvider.overrideWithValue(orgs),
        claimsProvider.overrideWithValue(claims),
        branchScopeProvider.overrideWithValue(
          BranchScope(
            options: const <String>['branch-1', 'branch-2'],
            selectedBranchId: selectedBranch,
            isOrgWide: false,
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    // The screen holds these with `ref.watch`; without an equivalent
    // subscription they auto-dispose across the first await.
    c.listen<AsyncValue<List<InGymRow>>>(inGymNowProvider, (_, _) {});
    c.listen<Set<String>>(checkOutControllerProvider, (_, _) {});
    return c;
  }

  CheckOutController notifier() =>
      container.read(checkOutControllerProvider.notifier);

  group('the roster', () {
    test('is asked for when the gym records check-out', () async {
      container = build();

      final List<InGymRow> rows = await container.read(inGymNowProvider.future);

      expect(rows.map((InGymRow r) => r.attendanceId), <String>['a-1']);
      expect(attendance.inGymCalls, 1);
    });

    test('is not even queried when it does not', () async {
      container = build(trackCheckOut: false);

      final List<InGymRow> rows = await container.read(inGymNowProvider.future);

      // Without check-outs it only ever grows, so the console never asks.
      expect(rows, isEmpty);
      expect(attendance.inGymCalls, 0);
    });

    test('is scoped to the branches the desk is looking at', () async {
      container = build(selectedBranch: 'branch-2');

      await container.read(inGymNowProvider.future);

      expect(attendance.lastBranchIds, <String>['branch-2']);
    });

    test('a check-in puts the person on it', () async {
      container = build();
      container.listen<bool>(checkInControllerProvider, (_, _) {});
      await container.read(inGymNowProvider.future);
      expect(attendance.inGymCalls, 1);

      attendance.roster = <InGymRow>[_person('a-1'), _person('a-2')];
      final CheckInOutcome outcome = await container
          .read(checkInControllerProvider.notifier)
          .checkIn(memberId: 'm-1', branchId: 'branch-1');
      final List<InGymRow> rows = await container.read(inGymNowProvider.future);

      expect(outcome, isA<CheckInRecorded>());
      expect(attendance.inGymCalls, 2);
      expect(rows, hasLength(2));
    });
  });

  group('checking out', () {
    test('closes the visit and re-reads the roster', () async {
      container = build();
      await container.read(inGymNowProvider.future);
      attendance.onCheckOut = (_) => attendance.roster = <InGymRow>[];

      final CheckOutOutcome outcome = await notifier().checkOut('a-1');

      expect(outcome, isA<CheckedOut>());
      expect(attendance.checkedOut, <String>['a-1']);
      expect(attendance.inGymCalls, 2);
      expect(container.read(inGymNowProvider).value, isEmpty);
    });

    test(
      're-reads the member\'s visits when it knows whose they are',
      () async {
        container = build();
        const AttendanceLogFilter filter = AttendanceLogFilter(memberId: 'm-1');
        container.listen<AsyncValue<AttendanceLogState>>(
          attendanceLogProvider(filter),
          (_, _) {},
        );
        await container.read(attendanceLogProvider(filter).future);
        expect(attendance.memberVisitReads, 1);

        await notifier().checkOut('a-1', memberId: 'm-1');
        await container.read(attendanceLogProvider(filter).future);

        expect(attendance.memberVisitReads, 2);
      },
    );

    test('a visit someone else closed first is told so, not failed', () async {
      container = build();
      attendance.checkOutResult = const CheckOutResult(
        ok: false,
        reason: 'already_checked_out',
      );

      final CheckOutOutcome outcome = await notifier().checkOut('a-1');

      expect(outcome, isA<AlreadyCheckedOut>());
      expect(kAlreadyCheckedOutMessage, 'They were already checked out.');
    });

    test(
      'is refused, without a round trip, once the gym turns it off',
      () async {
        container = build(trackCheckOut: false);

        final CheckOutOutcome outcome = await notifier().checkOut('a-1');

        // A stale roster, or a hand-made request: the console refuses the same
        // way rather than write a half-tracked visit.
        expect(outcome, isA<CheckOutFailed>());
        expect(
          (outcome as CheckOutFailed).failure.message,
          'Check-out is turned off for this gym.',
        );
        expect(attendance.checkedOut, isEmpty);
      },
    );

    test('a refusal from the database reaches the desk as a refusal', () async {
      container = build();
      attendance.checkOutError = const PostgrestException(
        message: 'permission denied',
        code: '42501',
      );

      final CheckOutOutcome outcome = await notifier().checkOut('a-1');

      expect(outcome, isA<CheckOutFailed>());
      expect((outcome as CheckOutFailed).failure.kind, FailureKind.refused);
      // The row is free to try again.
      expect(container.read(checkOutControllerProvider), isEmpty);
    });

    test('a double tap closes the visit once', () async {
      container = build();

      final Future<CheckOutOutcome> first = notifier().checkOut('a-1');
      final Future<CheckOutOutcome> second = notifier().checkOut('a-1');
      expect(container.read(checkOutControllerProvider), <String>{'a-1'});
      final List<CheckOutOutcome> both = await Future.wait(
        <Future<CheckOutOutcome>>[first, second],
      );

      expect(both[0], isA<CheckedOut>());
      expect(both[1], isA<CheckOutFailed>());
      expect(attendance.checkedOut, <String>['a-1']);
    });

    test('two different rows are independent', () async {
      container = build();
      attendance.roster = <InGymRow>[_person('a-1'), _person('a-2')];

      final Future<CheckOutOutcome> first = notifier().checkOut('a-1');
      final Future<CheckOutOutcome> second = notifier().checkOut('a-2');
      final List<CheckOutOutcome> both = await Future.wait(
        <Future<CheckOutOutcome>>[first, second],
      );

      expect(both.every((CheckOutOutcome o) => o is CheckedOut), isTrue);
      expect(attendance.checkedOut, <String>['a-1', 'a-2']);
    });
  });
}
