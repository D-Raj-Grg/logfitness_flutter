// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_pin.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MemberPinStatus _$MemberPinStatusFromJson(Map<String, dynamic> json) =>
    _MemberPinStatus(
      hasPin: json['has_pin'] as bool? ?? false,
      lockedUntil: json['locked_until'] == null
          ? null
          : DateTime.parse(json['locked_until'] as String),
      setAt: json['set_at'] == null
          ? null
          : DateTime.parse(json['set_at'] as String),
    );

Map<String, dynamic> _$MemberPinStatusToJson(_MemberPinStatus instance) =>
    <String, dynamic>{
      'has_pin': instance.hasPin,
      'locked_until': ?instance.lockedUntil?.toIso8601String(),
      'set_at': ?instance.setAt?.toIso8601String(),
    };
