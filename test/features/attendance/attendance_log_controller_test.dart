// The paged attendance log: keyset continuation, a total that is the true
// count and survives paging, and a failed page that does not blank the rows
// already read.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so overrides stay an
// untyped literal list (TASKS.md, Discovered, 2026-09-05).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/attendance/attendance_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/attendance/attendance_log_controller.dart';

AttendanceDetail _visit(int n) => AttendanceDetail(
  id: 'a-$n',
  memberId: 'm-$n',
  orgId: 'org-1',
  fullName: 'Member $n',
  checkedInAt: DateTime.utc(2026, 12, 10, 12).subtract(Duration(minutes: n)),
);

/// Serves `a-1 .. a-total` newest first, in keyset pages, and records each
/// call so a test can see what was asked for.
class _FakeAttendanceRepository implements AttendanceRepository {
  _FakeAttendanceRepository({required this.total});

  final int total;
  final List<Map<String, Object?>> calls = <Map<String, Object?>>[];

  /// When set, the next call throws this instead of answering.
  Object? failNext;

  /// When set, the next call waits for it.
  Completer<void>? gate;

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
    calls.add(<String, Object?>{
      'memberId': memberId,
      'branchIds': branchIds,
      'on': on,
      'to': to,
      'after': after?.id,
      'pageSize': pageSize,
    });
    final Completer<void>? wait = gate;
    if (wait != null) {
      gate = null;
      await wait.future;
    }
    final Object? failure = failNext;
    if (failure != null) {
      failNext = null;
      throw failure;
    }
    // Rows strictly after the cursor, as the database would return them.
    final int start = after == null ? 1 : int.parse(after.id.substring(2)) + 1;
    final List<AttendanceDetail> all = <AttendanceDetail>[
      for (int n = start; n <= total; n++) _visit(n),
    ];
    final bool hasMore = all.length > pageSize;
    return AttendanceLogResult(
      rows: hasMore ? all.sublist(0, pageSize) : all,
      // Only the first page is counted -- the repository's own rule.
      total: after == null ? total : null,
      hasMore: hasMore,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

ProviderContainer _container(_FakeAttendanceRepository repo) {
  final ProviderContainer container = ProviderContainer(
    overrides: [attendanceRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  const AttendanceLogFilter filter = AttendanceLogFilter(
    memberId: 'm-9',
    pageSize: 2,
  );

  test('the first page carries the true total, not the rows loaded', () async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository(total: 5);
    final ProviderContainer container = _container(repo);
    container.listen(attendanceLogProvider(filter), (_, _) {});

    final AttendanceLogState state = await container.read(
      attendanceLogProvider(filter).future,
    );

    expect(state.rows.map((AttendanceDetail r) => r.id), <String>[
      'a-1',
      'a-2',
    ]);
    expect(state.total, 5);
    expect(state.hasMore, isTrue);
    expect(state.next?.id, 'a-2');
    expect(repo.calls.single['memberId'], 'm-9');
    expect(repo.calls.single['after'], isNull);
  });

  test('loadMore continues after the last row and keeps the total', () async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository(total: 5);
    final ProviderContainer container = _container(repo);
    container.listen(attendanceLogProvider(filter), (_, _) {});
    await container.read(attendanceLogProvider(filter).future);

    await container.read(attendanceLogProvider(filter).notifier).loadMore();
    final AttendanceLogState second = container
        .read(attendanceLogProvider(filter))
        .requireValue;
    expect(second.rows.map((AttendanceDetail r) => r.id), <String>[
      'a-1',
      'a-2',
      'a-3',
      'a-4',
    ]);
    // The second page was not counted, so the total must come from the first.
    expect(second.total, 5);
    expect(repo.calls.last['after'], 'a-2');

    await container.read(attendanceLogProvider(filter).notifier).loadMore();
    final AttendanceLogState last = container
        .read(attendanceLogProvider(filter))
        .requireValue;
    expect(last.rows, hasLength(5));
    expect(last.hasMore, isFalse);
    expect(last.next, isNull);
    expect(last.total, 5);
  });

  test('loadMore does nothing once the list has ended', () async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository(total: 2);
    final ProviderContainer container = _container(repo);
    container.listen(attendanceLogProvider(filter), (_, _) {});
    await container.read(attendanceLogProvider(filter).future);

    await container.read(attendanceLogProvider(filter).notifier).loadMore();

    expect(repo.calls, hasLength(1));
  });

  test('a fling cannot queue the same page twice', () async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository(total: 5);
    final ProviderContainer container = _container(repo);
    container.listen(attendanceLogProvider(filter), (_, _) {});
    await container.read(attendanceLogProvider(filter).future);

    repo.gate = Completer<void>();
    final Completer<void> release = repo.gate!;
    final AttendanceLog notifier = container.read(
      attendanceLogProvider(filter).notifier,
    );
    final Future<void> first = notifier.loadMore();
    final Future<void> second = notifier.loadMore();
    release.complete();
    await Future.wait(<Future<void>>[first, second]);

    // One initial read, one continuation.
    expect(repo.calls, hasLength(2));
    expect(
      container.read(attendanceLogProvider(filter)).requireValue.rows,
      hasLength(4),
    );
  });

  test('a failed page keeps the rows and says so', () async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository(total: 5);
    final ProviderContainer container = _container(repo);
    container.listen(attendanceLogProvider(filter), (_, _) {});
    await container.read(attendanceLogProvider(filter).future);

    repo.failNext = const AppFailure(FailureKind.offline, 'No connection.');
    await container.read(attendanceLogProvider(filter).notifier).loadMore();

    final AttendanceLogState state = container
        .read(attendanceLogProvider(filter))
        .requireValue;
    expect(state.rows, hasLength(2));
    expect(state.loadingMore, isFalse);
    expect(state.appendFailure?.kind, FailureKind.offline);

    // And it is retryable: the cursor was not lost.
    await container.read(attendanceLogProvider(filter).notifier).loadMore();
    final AttendanceLogState retried = container
        .read(attendanceLogProvider(filter))
        .requireValue;
    expect(retried.rows, hasLength(4));
    expect(retried.appendFailure, isNull);
  });

  test('an empty log has a total of zero and nothing more', () async {
    final _FakeAttendanceRepository repo = _FakeAttendanceRepository(total: 0);
    final ProviderContainer container = _container(repo);
    container.listen(attendanceLogProvider(filter), (_, _) {});

    final AttendanceLogState state = await container.read(
      attendanceLogProvider(filter).future,
    );

    expect(state.rows, isEmpty);
    expect(state.total, 0);
    expect(state.hasMore, isFalse);
  });

  group('AttendanceLogFilter', () {
    test('equal filters are one family member, whatever list instance', () {
      expect(
        AttendanceLogFilter(branchIds: <String>['b1', 'b2']),
        AttendanceLogFilter(branchIds: <String>['b1', 'b2']),
      );
      expect(
        AttendanceLogFilter(branchIds: <String>['b1', 'b2']).hashCode,
        AttendanceLogFilter(branchIds: <String>['b1', 'b2']).hashCode,
      );
      expect(
        const AttendanceLogFilter(),
        isNot(AttendanceLogFilter(branchIds: <String>[])),
      );
      expect(
        AttendanceLogFilter(on: DateTime.utc(2026, 12, 10)),
        isNot(AttendanceLogFilter(on: DateTime.utc(2026, 12, 9))),
      );
    });
  });
}
