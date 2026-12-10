// What the attendance log asks Postgres for, pinned without a network.
//
// `listAttendance` is a round trip to PostgREST and cannot be faked (see
// `members_repository_test.dart`); the two decisions in it that are easy to
// get silently wrong are pure and live here instead: which day filter a
// window means, and where the next page starts.
//
// Parity target: `listAttendance` in `logfitness_saas/lib/db/attendance.ts`.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/attendance/attendance_repository.dart';

void main() {
  group('attendanceDayWindow', () {
    test('one day is an equality on attended_on', () {
      final AttendanceDayWindow window = attendanceDayWindow(
        DateTime.utc(2026, 12, 10),
        null,
      );
      expect(window.eq, '2026-12-10');
      expect(window.gte, isNull);
      expect(window.lte, isNull);
    });

    test('a window is inclusive at both ends', () {
      final AttendanceDayWindow window = attendanceDayWindow(
        DateTime.utc(2026, 12, 4),
        DateTime.utc(2026, 12, 10),
      );
      expect(window.eq, isNull);
      expect(window.gte, '2026-12-04');
      expect(window.lte, '2026-12-10');
    });

    test('To equal to From is still one day', () {
      final AttendanceDayWindow window = attendanceDayWindow(
        DateTime.utc(2026, 12, 10),
        DateTime.utc(2026, 12, 10),
      );
      expect(window.eq, '2026-12-10');
      expect(window.gte, isNull);
    });

    test('no From means no day filter at all', () {
      final AttendanceDayWindow window = attendanceDayWindow(null, null);
      expect(window.eq, isNull);
      expect(window.gte, isNull);
      expect(window.lte, isNull);
    });
  });

  group('attendanceAfter', () {
    test('continues strictly after the cursor row, id breaking a tie', () {
      final AttendanceCursor cursor = AttendanceCursor(
        checkedInAt: DateTime.utc(2026, 12, 10, 5, 30, 15, 123, 456),
        id: 'a-9',
      );
      expect(
        attendanceAfter(cursor),
        'checked_in_at.lt.2026-12-10T05:30:15.123456Z,'
        'and(checked_in_at.eq.2026-12-10T05:30:15.123456Z,id.lt.a-9)',
      );
    });

    test('an instant is sent as UTC whatever zone it was built in', () {
      final AttendanceCursor cursor = AttendanceCursor(
        checkedInAt: DateTime.parse('2026-12-10T11:15:00+05:45'),
        id: 'a-1',
      );
      expect(
        attendanceAfter(cursor),
        startsWith('checked_in_at.lt.2026-12-10T05:30:00.000Z,'),
      );
    });
  });

  group('AttendanceLogResult', () {
    AttendanceDetail visit(String id, DateTime at) =>
        AttendanceDetail(id: id, memberId: 'm', orgId: 'o', checkedInAt: at);

    test('hands back the last row as the cursor while there is more', () {
      final AttendanceLogResult page = AttendanceLogResult(
        rows: <AttendanceDetail>[
          visit('a-2', DateTime.utc(2026, 12, 10, 6)),
          visit('a-1', DateTime.utc(2026, 12, 10, 5)),
        ],
        total: 5,
        hasMore: true,
      );
      expect(page.next?.id, 'a-1');
      expect(page.next?.checkedInAt, DateTime.utc(2026, 12, 10, 5));
    });

    test('has no cursor on the last page', () {
      final AttendanceLogResult page = AttendanceLogResult(
        rows: <AttendanceDetail>[visit('a-1', DateTime.utc(2026, 12, 10, 5))],
        total: 1,
        hasMore: false,
      );
      expect(page.next, isNull);
    });

    test('has no cursor when the last row cannot make one', () {
      final AttendanceLogResult page = AttendanceLogResult(
        rows: const <AttendanceDetail>[
          AttendanceDetail(id: 'a-1', memberId: 'm', orgId: 'o'),
        ],
        total: 2,
        hasMore: true,
      );
      expect(page.next, isNull);
    });
  });
}
