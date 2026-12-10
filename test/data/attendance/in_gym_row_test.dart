// `in_gym_now` is not `attendance_detail`: it renames `id` to `attendance_id`
// and narrows the columns. Decoding it as an `AttendanceDetail` fails on the
// first row, so the roster has a model of its own.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/attendance/attendance_rpc_results.dart';
import 'package:logfitness_flutter/data/attendance/in_gym_row.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

Map<String, dynamic> _row({
  String? photoPath,
  int dueRaw = 150000,
  String membershipStatus = 'active',
}) => <String, dynamic>{
  'attendance_id': '11111111-1111-1111-1111-111111111111',
  'member_id': '22222222-2222-2222-2222-222222222222',
  'member_code': 'M-0042',
  'full_name': 'Anjali Shrestha',
  'phone': '9800000000',
  'photo_path': photoPath,
  'branch_id': '44444444-4444-4444-4444-444444444444',
  'branch_name': 'Thamel',
  'checked_in_at': '2026-09-09T00:45:00+00:00',
  'minutes_in': 75,
  'membership_status': membershipStatus,
  'days_to_expiry': 12,
  'due_paisa': dueRaw,
};

void main() {
  test('maps a realistic in_gym_now row', () {
    final InGymRow row = InGymRow.fromJson(_row(photoPath: 'org/m/1.jpg'));

    expect(row.attendanceId, '11111111-1111-1111-1111-111111111111');
    expect(row.memberId, '22222222-2222-2222-2222-222222222222');
    expect(row.fullName, 'Anjali Shrestha');
    expect(row.memberCode, 'M-0042');
    expect(row.photoPath, 'org/m/1.jpg');
    expect(row.branchName, 'Thamel');
    expect(row.checkedInAt, DateTime.utc(2026, 9, 9, 0, 45));
    expect(row.minutesIn, 75);
    expect(row.membershipStatus, MembershipStatus.active);
    expect(row.daysToExpiry, 12);
    // Integer paisa end to end.
    expect(row.duePaisa, 150000);
  });

  test('a member with no photo, no phone and no dues is still a row', () {
    final Map<String, dynamic> json = _row(dueRaw: 0)
      ..['phone'] = null
      ..['member_code'] = null
      ..['membership_status'] = null
      ..['days_to_expiry'] = null;

    final InGymRow row = InGymRow.fromJson(json);

    expect(row.photoPath, isNull);
    expect(row.phone, isNull);
    expect(row.memberCode, isNull);
    expect(row.membershipStatus, isNull);
    expect(row.duePaisa, 0);
  });

  group('CheckOutResult (check_out_member)', () {
    test('a recorded check-out', () {
      final CheckOutResult result = CheckOutResult.fromJson(<String, dynamic>{
        'ok': true,
        'reason': null,
        'attendance_id': '11111111-1111-1111-1111-111111111111',
        'checked_in_at': '2026-09-09T00:45:00+00:00',
        'checked_out_at': '2026-09-09T02:00:00+00:00',
      });

      expect(result.ok, isTrue);
      expect(result.reason, isNull);
      expect(result.checkedOutAt, DateTime.utc(2026, 9, 9, 2));
    });

    test('someone else closed the visit first: not ok, and not an error', () {
      final CheckOutResult result = CheckOutResult.fromJson(<String, dynamic>{
        'ok': false,
        'reason': 'already_checked_out',
        'attendance_id': '11111111-1111-1111-1111-111111111111',
        'checked_out_at': '2026-09-09T02:00:00+00:00',
      });

      expect(result.ok, isFalse);
      expect(result.reason, 'already_checked_out');
      expect(result.checkedInAt, isNull);
    });

    test('a reason this build does not know does not break decoding', () {
      final CheckOutResult result = CheckOutResult.fromJson(<String, dynamic>{
        'ok': false,
        'reason': 'something_newer',
      });

      expect(result.ok, isFalse);
    });
  });
}
