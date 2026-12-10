// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staff_card.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StaffCard _$StaffCardFromJson(Map<String, dynamic> json) => _StaffCard(
  id: json['id'] as String,
  orgId: json['org_id'] as String,
  staffId: json['staff_id'] as String,
  cardUid: json['card_uid'] as String,
  assignedBy: json['assigned_by'] as String?,
  assignedAt: DateTime.parse(json['assigned_at'] as String),
  revokedAt: json['revoked_at'] == null
      ? null
      : DateTime.parse(json['revoked_at'] as String),
  revokedBy: json['revoked_by'] as String?,
  revokeReason: json['revoke_reason'] as String?,
  assignerName: _readAssignerName(json, 'assigner_name') as String?,
);

Map<String, dynamic> _$StaffCardToJson(_StaffCard instance) =>
    <String, dynamic>{
      'id': instance.id,
      'org_id': instance.orgId,
      'staff_id': instance.staffId,
      'card_uid': instance.cardUid,
      'assigned_by': ?instance.assignedBy,
      'assigned_at': instance.assignedAt.toIso8601String(),
      'revoked_at': ?instance.revokedAt?.toIso8601String(),
      'revoked_by': ?instance.revokedBy,
      'revoke_reason': ?instance.revokeReason,
      'assigner_name': ?instance.assignerName,
    };
