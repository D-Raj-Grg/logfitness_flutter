// One person in the building right now: a row of `in_gym_now`.
//
// Not an `attendance_detail` row, though it is built from one. The function
// renames and narrows: `attendance_id` instead of `id`, `minutes_in` worked out
// by the database at the moment of the call, and the check-in-time snapshots
// (`membership_status`, `days_to_expiry`, `due_paisa`) without the `_at_checkin`
// suffix. Decoding it as an `AttendanceDetail` fails on the first row, which is
// how this model came to exist; read the function in
// `logfitness_saas/supabase/migrations/20260908100000_reports_take_branch_lists.sql`
// before changing anything here.
//
// `due_paisa` is what the member owed when they walked in, not what they owe
// now. The console's roster shows it under their name regardless, because the
// desk's question is "did anyone let in someone who owes?".
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'in_gym_row.freezed.dart';
part 'in_gym_row.g.dart';

@freezed
abstract class InGymRow with _$InGymRow {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory InGymRow({
    // The visit, which is what `check_out_member` closes.
    required String attendanceId,
    required String memberId,
    required String fullName,
    required DateTime checkedInAt,
    // Whole minutes since check-in, as the database counted them when it
    // answered. Stale by however long the roster has been on screen.
    required int minutesIn,
    String? memberCode,
    String? phone,
    String? photoPath,
    String? branchId,
    String? branchName,
    MembershipStatus? membershipStatus,
    int? daysToExpiry,
    // Money is integer paisa end to end.
    @Default(0) int duePaisa,
  }) = _InGymRow;

  factory InGymRow.fromJson(Map<String, dynamic> json) =>
      _$InGymRowFromJson(json);
}
