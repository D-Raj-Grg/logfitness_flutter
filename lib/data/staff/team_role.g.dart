// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'team_role.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PermissionDef _$PermissionDefFromJson(Map<String, dynamic> json) =>
    _PermissionDef(
      key: json['key'] as String,
      grp: json['grp'] as String,
      label: json['label'] as String,
      sort: (json['sort'] as num?)?.toInt() ?? 0,
      allowedRoles: (json['allowed_roles'] as List<dynamic>)
          .map((e) => $enumDecode(_$StaffRoleEnumMap, e))
          .toList(),
    );

Map<String, dynamic> _$PermissionDefToJson(_PermissionDef instance) =>
    <String, dynamic>{
      'key': instance.key,
      'grp': instance.grp,
      'label': instance.label,
      'sort': instance.sort,
      'allowed_roles': instance.allowedRoles
          .map((e) => _$StaffRoleEnumMap[e]!)
          .toList(),
    };

const _$StaffRoleEnumMap = {
  StaffRole.owner: 'owner',
  StaffRole.manager: 'manager',
  StaffRole.frontDesk: 'front_desk',
  StaffRole.trainer: 'trainer',
};
