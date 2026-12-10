// A staff member's own clock-ins: one `staff_attendance_detail` row per shift,
// and the `staff_attendance_summary()` totals over a date window. See
// `logfitness_saas/supabase/migrations/20261104110100_staff_attendance.sql`
// and `20261104110300_staff_attendance_summary_fix.sql` (the newest summary).
//
// A shift nobody clocked out of is closed by the system after 16 hours
// *without* an end time (`auto_closed`), so a shift's length is unknown
// rather than guessed; [StaffShift.workedMinutes] says so with `null`.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/format/plain_date.dart';

part 'staff_attendance.freezed.dart';
part 'staff_attendance.g.dart';

/// One row of `staff_attendance_summary(p_staff_id, p_from, p_to)`.
@freezed
abstract class StaffAttendanceSummary with _$StaffAttendanceSummary {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory StaffAttendanceSummary({
    DateTime? lastClockInAt,
    @NullablePlainDateConverter() DateTime? lastAttendedOn,
    @Default(false) bool onShift,
    @Default(0) int lifetimeDays,
    @Default(0) int daysInRange,
    @Default(0) int minutesInRange,
    @Default(0) int openShiftsInRange,

    /// Shifts in the window closed without a clock-out; their time is not in
    /// [minutesInRange].
    @Default(0) int forgottenShiftsInRange,
  }) = _StaffAttendanceSummary;

  factory StaffAttendanceSummary.fromJson(Map<String, dynamic> json) =>
      _$StaffAttendanceSummaryFromJson(json);
}

/// One row of `staff_attendance_detail`.
@freezed
abstract class StaffShift with _$StaffShift {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory StaffShift({
    required String id,
    required String orgId,
    required String staffId,
    String? staffName,
    required String branchId,
    required String branchName,
    String? deviceId,
    String? deviceName,
    required DateTime clockedInAt,
    DateTime? clockedOutAt,
    @PlainDateConverter() required DateTime attendedOn,

    /// `card`, `offline_card` or `manual` (a check constraint, not an enum).
    required String inSource,
    String? outSource,
    @Default(false) bool autoClosed,
    String? notes,
  }) = _StaffShift;

  const StaffShift._();

  factory StaffShift.fromJson(Map<String, dynamic> json) =>
      _$StaffShiftFromJson(json);

  /// Still clocked in: no clock-out and not closed by the system.
  bool get isOpen => clockedOutAt == null && !autoClosed;

  /// Whole minutes worked, or `null` when there is no clock-out to count to.
  int? get workedMinutes {
    final DateTime? out = clockedOutAt;
    if (out == null) return null;
    final int minutes = (out.difference(clockedInAt).inSeconds / 60).round();
    return minutes < 0 ? 0 : minutes;
  }
}

/// A page of shifts and how many there are in total.
class StaffShiftPage {
  const StaffShiftPage({
    required this.rows,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<StaffShift> rows;
  final int total;
  final int page;
  final int pageSize;

  int get pageCount => total <= 0 ? 1 : (total + pageSize - 1) ~/ pageSize;
}
