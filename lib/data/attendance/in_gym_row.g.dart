// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'in_gym_row.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_InGymRow _$InGymRowFromJson(Map<String, dynamic> json) => _InGymRow(
  attendanceId: json['attendance_id'] as String,
  memberId: json['member_id'] as String,
  fullName: json['full_name'] as String,
  checkedInAt: DateTime.parse(json['checked_in_at'] as String),
  minutesIn: (json['minutes_in'] as num).toInt(),
  memberCode: json['member_code'] as String?,
  phone: json['phone'] as String?,
  photoPath: json['photo_path'] as String?,
  branchId: json['branch_id'] as String?,
  branchName: json['branch_name'] as String?,
  membershipStatus: $enumDecodeNullable(
    _$MembershipStatusEnumMap,
    json['membership_status'],
  ),
  daysToExpiry: (json['days_to_expiry'] as num?)?.toInt(),
  duePaisa: (json['due_paisa'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$InGymRowToJson(_InGymRow instance) => <String, dynamic>{
  'attendance_id': instance.attendanceId,
  'member_id': instance.memberId,
  'full_name': instance.fullName,
  'checked_in_at': instance.checkedInAt.toIso8601String(),
  'minutes_in': instance.minutesIn,
  'member_code': ?instance.memberCode,
  'phone': ?instance.phone,
  'photo_path': ?instance.photoPath,
  'branch_id': ?instance.branchId,
  'branch_name': ?instance.branchName,
  'membership_status': ?_$MembershipStatusEnumMap[instance.membershipStatus],
  'days_to_expiry': ?instance.daysToExpiry,
  'due_paisa': instance.duePaisa,
};

const _$MembershipStatusEnumMap = {
  MembershipStatus.upcoming: 'upcoming',
  MembershipStatus.active: 'active',
  MembershipStatus.frozen: 'frozen',
  MembershipStatus.expired: 'expired',
  MembershipStatus.cancelled: 'cancelled',
};
