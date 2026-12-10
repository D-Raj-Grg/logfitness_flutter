// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staff_role.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StaffRoleOption _$StaffRoleOptionFromJson(Map<String, dynamic> json) =>
    _StaffRoleOption(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      color: json['color'] as String? ?? 'slate',
      baseRole: $enumDecode(_$StaffRoleEnumMap, json['base_role']),
      isSystem: json['is_system'] as bool? ?? false,
    );

Map<String, dynamic> _$StaffRoleOptionToJson(_StaffRoleOption instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': ?instance.description,
      'color': instance.color,
      'base_role': _$StaffRoleEnumMap[instance.baseRole]!,
      'is_system': instance.isSystem,
    };

const _$StaffRoleEnumMap = {
  StaffRole.owner: 'owner',
  StaffRole.manager: 'manager',
  StaffRole.frontDesk: 'front_desk',
  StaffRole.trainer: 'trainer',
};
