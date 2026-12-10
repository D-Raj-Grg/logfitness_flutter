// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staff_attendance.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StaffAttendanceSummary _$StaffAttendanceSummaryFromJson(
  Map<String, dynamic> json,
) => _StaffAttendanceSummary(
  lastClockInAt: json['last_clock_in_at'] == null
      ? null
      : DateTime.parse(json['last_clock_in_at'] as String),
  lastAttendedOn: const NullablePlainDateConverter().fromJson(
    json['last_attended_on'] as String?,
  ),
  onShift: json['on_shift'] as bool? ?? false,
  lifetimeDays: (json['lifetime_days'] as num?)?.toInt() ?? 0,
  daysInRange: (json['days_in_range'] as num?)?.toInt() ?? 0,
  minutesInRange: (json['minutes_in_range'] as num?)?.toInt() ?? 0,
  openShiftsInRange: (json['open_shifts_in_range'] as num?)?.toInt() ?? 0,
  forgottenShiftsInRange:
      (json['forgotten_shifts_in_range'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$StaffAttendanceSummaryToJson(
  _StaffAttendanceSummary instance,
) => <String, dynamic>{
  'last_clock_in_at': ?instance.lastClockInAt?.toIso8601String(),
  'last_attended_on': ?const NullablePlainDateConverter().toJson(
    instance.lastAttendedOn,
  ),
  'on_shift': instance.onShift,
  'lifetime_days': instance.lifetimeDays,
  'days_in_range': instance.daysInRange,
  'minutes_in_range': instance.minutesInRange,
  'open_shifts_in_range': instance.openShiftsInRange,
  'forgotten_shifts_in_range': instance.forgottenShiftsInRange,
};

_StaffShift _$StaffShiftFromJson(Map<String, dynamic> json) => _StaffShift(
  id: json['id'] as String,
  orgId: json['org_id'] as String,
  staffId: json['staff_id'] as String,
  staffName: json['staff_name'] as String?,
  branchId: json['branch_id'] as String,
  branchName: json['branch_name'] as String,
  deviceId: json['device_id'] as String?,
  deviceName: json['device_name'] as String?,
  clockedInAt: DateTime.parse(json['clocked_in_at'] as String),
  clockedOutAt: json['clocked_out_at'] == null
      ? null
      : DateTime.parse(json['clocked_out_at'] as String),
  attendedOn: const PlainDateConverter().fromJson(
    json['attended_on'] as String,
  ),
  inSource: json['in_source'] as String,
  outSource: json['out_source'] as String?,
  autoClosed: json['auto_closed'] as bool? ?? false,
  notes: json['notes'] as String?,
);

Map<String, dynamic> _$StaffShiftToJson(_StaffShift instance) =>
    <String, dynamic>{
      'id': instance.id,
      'org_id': instance.orgId,
      'staff_id': instance.staffId,
      'staff_name': ?instance.staffName,
      'branch_id': instance.branchId,
      'branch_name': instance.branchName,
      'device_id': ?instance.deviceId,
      'device_name': ?instance.deviceName,
      'clocked_in_at': instance.clockedInAt.toIso8601String(),
      'clocked_out_at': ?instance.clockedOutAt?.toIso8601String(),
      'attended_on': const PlainDateConverter().toJson(instance.attendedOn),
      'in_source': instance.inSource,
      'out_source': ?instance.outSource,
      'auto_closed': instance.autoClosed,
      'notes': ?instance.notes,
    };
