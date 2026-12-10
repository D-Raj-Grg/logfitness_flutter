// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_stock.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CardStock _$CardStockFromJson(Map<String, dynamic> json) => _CardStock(
  id: json['id'] as String,
  orgId: json['org_id'] as String,
  cardNo: (json['card_no'] as num).toInt(),
  cardUid: json['card_uid'] as String?,
  status: $enumDecode(_$CardStockStatusEnumMap, json['status']),
  statusReason: json['status_reason'] as String?,
  batchId: json['batch_id'] as String?,
  designId: json['design_id'] as String?,
  createdBy: json['created_by'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$CardStockToJson(_CardStock instance) =>
    <String, dynamic>{
      'id': instance.id,
      'org_id': instance.orgId,
      'card_no': instance.cardNo,
      'card_uid': ?instance.cardUid,
      'status': _$CardStockStatusEnumMap[instance.status]!,
      'status_reason': ?instance.statusReason,
      'batch_id': ?instance.batchId,
      'design_id': ?instance.designId,
      'created_by': ?instance.createdBy,
      'created_at': instance.createdAt.toIso8601String(),
      'updated_at': instance.updatedAt.toIso8601String(),
    };

const _$CardStockStatusEnumMap = {
  CardStockStatus.free: 'free',
  CardStockStatus.lost: 'lost',
  CardStockStatus.retired: 'retired',
};

_CardStockOverview _$CardStockOverviewFromJson(Map<String, dynamic> json) =>
    _CardStockOverview(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      cardNo: (json['card_no'] as num).toInt(),
      cardNoText: json['card_no_text'] as String,
      cardUid: json['card_uid'] as String?,
      status: $enumDecode(_$CardStockStatusEnumMap, json['status']),
      statusReason: json['status_reason'] as String?,
      batchId: json['batch_id'] as String?,
      designId: json['design_id'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      holderKind: $enumDecodeNullable(
        _$CardStockHolderKindEnumMap,
        json['holder_kind'],
      ),
      effectiveStatus: $enumDecode(
        _$CardStockEffectiveStatusEnumMap,
        json['effective_status'],
      ),
      memberId: json['member_id'] as String?,
      memberCode: json['member_code'] as String?,
      holderName: json['holder_name'] as String?,
      assignedAt: json['assigned_at'] == null
          ? null
          : DateTime.parse(json['assigned_at'] as String),
    );

Map<String, dynamic> _$CardStockOverviewToJson(_CardStockOverview instance) =>
    <String, dynamic>{
      'id': instance.id,
      'org_id': instance.orgId,
      'card_no': instance.cardNo,
      'card_no_text': instance.cardNoText,
      'card_uid': ?instance.cardUid,
      'status': _$CardStockStatusEnumMap[instance.status]!,
      'status_reason': ?instance.statusReason,
      'batch_id': ?instance.batchId,
      'design_id': ?instance.designId,
      'created_by': ?instance.createdBy,
      'created_at': instance.createdAt.toIso8601String(),
      'updated_at': instance.updatedAt.toIso8601String(),
      'holder_kind': ?_$CardStockHolderKindEnumMap[instance.holderKind],
      'effective_status':
          _$CardStockEffectiveStatusEnumMap[instance.effectiveStatus]!,
      'member_id': ?instance.memberId,
      'member_code': ?instance.memberCode,
      'holder_name': ?instance.holderName,
      'assigned_at': ?instance.assignedAt?.toIso8601String(),
    };

const _$CardStockHolderKindEnumMap = {
  CardStockHolderKind.member: 'member',
  CardStockHolderKind.staff: 'staff',
};

const _$CardStockEffectiveStatusEnumMap = {
  CardStockEffectiveStatus.assigned: 'assigned',
  CardStockEffectiveStatus.free: 'free',
  CardStockEffectiveStatus.lost: 'lost',
  CardStockEffectiveStatus.retired: 'retired',
};
