// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staff_member.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StaffMember _$StaffMemberFromJson(Map<String, dynamic> json) => _StaffMember(
  id: json['id'] as String,
  fullName: json['full_name'] as String,
  email: json['email'] as String,
  phone: json['phone'] as String?,
  role: $enumDecode(_$StaffRoleEnumMap, json['role']),
  roleId: json['role_id'] as String?,
  branchIds:
      (json['branch_ids'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  status: $enumDecode(_$StaffStatusEnumMap, json['status']),
  invitedAt: json['invited_at'] == null
      ? null
      : DateTime.parse(json['invited_at'] as String),
  acceptedAt: json['accepted_at'] == null
      ? null
      : DateTime.parse(json['accepted_at'] as String),
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  deletedAt: json['deleted_at'] == null
      ? null
      : DateTime.parse(json['deleted_at'] as String),
);

Map<String, dynamic> _$StaffMemberToJson(_StaffMember instance) =>
    <String, dynamic>{
      'id': instance.id,
      'full_name': instance.fullName,
      'email': instance.email,
      'phone': ?instance.phone,
      'role': _$StaffRoleEnumMap[instance.role]!,
      'role_id': ?instance.roleId,
      'branch_ids': instance.branchIds,
      'status': _$StaffStatusEnumMap[instance.status]!,
      'invited_at': ?instance.invitedAt?.toIso8601String(),
      'accepted_at': ?instance.acceptedAt?.toIso8601String(),
      'created_at': ?instance.createdAt?.toIso8601String(),
      'deleted_at': ?instance.deletedAt?.toIso8601String(),
    };

const _$StaffRoleEnumMap = {
  StaffRole.owner: 'owner',
  StaffRole.manager: 'manager',
  StaffRole.frontDesk: 'front_desk',
  StaffRole.trainer: 'trainer',
};

const _$StaffStatusEnumMap = {
  StaffStatus.invited: 'invited',
  StaffStatus.active: 'active',
  StaffStatus.inactive: 'inactive',
};
