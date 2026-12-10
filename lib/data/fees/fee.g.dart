// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fee.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Fee _$FeeFromJson(Map<String, dynamic> json) => _Fee(
  id: json['id'] as String,
  orgId: json['org_id'] as String,
  name: json['name'] as String,
  chargeRule: $enumDecode(_$FeeChargeRuleEnumMap, json['charge_rule']),
  amountPaisa: (json['amount_paisa'] as num).toInt(),
  allPlans: json['all_plans'] as bool,
  planIds: (json['plan_ids'] as List<dynamic>).map((e) => e as String).toList(),
  isActive: json['is_active'] as bool,
  sortOrder: (json['sort_order'] as num).toInt(),
);

Map<String, dynamic> _$FeeToJson(_Fee instance) => <String, dynamic>{
  'id': instance.id,
  'org_id': instance.orgId,
  'name': instance.name,
  'charge_rule': _$FeeChargeRuleEnumMap[instance.chargeRule]!,
  'amount_paisa': instance.amountPaisa,
  'all_plans': instance.allPlans,
  'plan_ids': instance.planIds,
  'is_active': instance.isActive,
  'sort_order': instance.sortOrder,
};

const _$FeeChargeRuleEnumMap = {
  FeeChargeRule.once: 'once',
  FeeChargeRule.everySale: 'every_sale',
};
