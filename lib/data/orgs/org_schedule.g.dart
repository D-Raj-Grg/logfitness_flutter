// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'org_schedule.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OrgHoliday _$OrgHolidayFromJson(Map<String, dynamic> json) => _OrgHoliday(
  id: json['id'] as String,
  onDate: const PlainDateConverter().fromJson(json['on_date'] as String),
  name: json['name'] as String,
);

Map<String, dynamic> _$OrgHolidayToJson(_OrgHoliday instance) =>
    <String, dynamic>{
      'id': instance.id,
      'on_date': const PlainDateConverter().toJson(instance.onDate),
      'name': instance.name,
    };
