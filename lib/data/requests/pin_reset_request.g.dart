// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pin_reset_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PinResetRequest _$PinResetRequestFromJson(Map<String, dynamic> json) =>
    _PinResetRequest(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      memberId: json['member_id'] as String,
      status: $enumDecode(_$PinResetRequestStatusEnumMap, json['status']),
      requestCount: (json['request_count'] as num).toInt(),
      requestedAt: DateTime.parse(json['requested_at'] as String),
      lastRequestedAt: DateTime.parse(json['last_requested_at'] as String),
      delivery: json['delivery'] as String?,
      handledBy: json['handled_by'] as String?,
      handledAt: json['handled_at'] == null
          ? null
          : DateTime.parse(json['handled_at'] as String),
    );

Map<String, dynamic> _$PinResetRequestToJson(_PinResetRequest instance) =>
    <String, dynamic>{
      'id': instance.id,
      'org_id': instance.orgId,
      'member_id': instance.memberId,
      'status': _$PinResetRequestStatusEnumMap[instance.status]!,
      'request_count': instance.requestCount,
      'requested_at': instance.requestedAt.toIso8601String(),
      'last_requested_at': instance.lastRequestedAt.toIso8601String(),
      'delivery': ?instance.delivery,
      'handled_by': ?instance.handledBy,
      'handled_at': ?instance.handledAt?.toIso8601String(),
    };

const _$PinResetRequestStatusEnumMap = {
  PinResetRequestStatus.pending: 'pending',
  PinResetRequestStatus.done: 'done',
  PinResetRequestStatus.rejected: 'rejected',
};

_PinResetRequestMember _$PinResetRequestMemberFromJson(
  Map<String, dynamic> json,
) => _PinResetRequestMember(
  id: json['id'] as String,
  fullName: json['full_name'] as String,
  memberCode: json['member_code'] as String,
  phone: json['phone'] as String,
  homeBranchId: json['home_branch_id'] as String,
  cardNo: (json['card_no'] as num?)?.toInt(),
);

Map<String, dynamic> _$PinResetRequestMemberToJson(
  _PinResetRequestMember instance,
) => <String, dynamic>{
  'id': instance.id,
  'full_name': instance.fullName,
  'member_code': instance.memberCode,
  'phone': instance.phone,
  'home_branch_id': instance.homeBranchId,
  'card_no': ?instance.cardNo,
};
