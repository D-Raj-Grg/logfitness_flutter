// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'membership_freeze.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MembershipFreeze _$MembershipFreezeFromJson(Map<String, dynamic> json) =>
    _MembershipFreeze(
      id: json['id'] as String,
      membershipId: json['membership_id'] as String,
      frozenOn: const PlainDateConverter().fromJson(
        json['frozen_on'] as String,
      ),
      plannedUntil: const NullablePlainDateConverter().fromJson(
        json['planned_until'] as String?,
      ),
      resumedOn: const NullablePlainDateConverter().fromJson(
        json['resumed_on'] as String?,
      ),
      days: (json['days'] as num?)?.toInt(),
      endedBy: json['ended_by'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      planName: json['plan_name'] as String?,
    );

Map<String, dynamic> _$MembershipFreezeToJson(
  _MembershipFreeze instance,
) => <String, dynamic>{
  'id': instance.id,
  'membership_id': instance.membershipId,
  'frozen_on': const PlainDateConverter().toJson(instance.frozenOn),
  'planned_until': ?const NullablePlainDateConverter().toJson(
    instance.plannedUntil,
  ),
  'resumed_on': ?const NullablePlainDateConverter().toJson(instance.resumedOn),
  'days': ?instance.days,
  'ended_by': ?instance.endedBy,
  'notes': ?instance.notes,
  'created_at': instance.createdAt.toIso8601String(),
  'plan_name': ?instance.planName,
};
