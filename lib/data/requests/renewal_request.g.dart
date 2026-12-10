// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'renewal_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RenewalRequest _$RenewalRequestFromJson(Map<String, dynamic> json) =>
    _RenewalRequest(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      memberId: json['member_id'] as String,
      phone: json['phone'] as String?,
      note: json['note'] as String?,
      status: $enumDecode(_$RenewalRequestStatusEnumMap, json['status']),
      requestCount: (json['request_count'] as num).toInt(),
      requestedAt: DateTime.parse(json['requested_at'] as String),
      lastRequestedAt: DateTime.parse(json['last_requested_at'] as String),
      handledBy: json['handled_by'] as String?,
      handledAt: json['handled_at'] == null
          ? null
          : DateTime.parse(json['handled_at'] as String),
      handledNote: json['handled_note'] as String?,
    );

Map<String, dynamic> _$RenewalRequestToJson(_RenewalRequest instance) =>
    <String, dynamic>{
      'id': instance.id,
      'org_id': instance.orgId,
      'member_id': instance.memberId,
      'phone': ?instance.phone,
      'note': ?instance.note,
      'status': _$RenewalRequestStatusEnumMap[instance.status]!,
      'request_count': instance.requestCount,
      'requested_at': instance.requestedAt.toIso8601String(),
      'last_requested_at': instance.lastRequestedAt.toIso8601String(),
      'handled_by': ?instance.handledBy,
      'handled_at': ?instance.handledAt?.toIso8601String(),
      'handled_note': ?instance.handledNote,
    };

const _$RenewalRequestStatusEnumMap = {
  RenewalRequestStatus.pending: 'pending',
  RenewalRequestStatus.done: 'done',
  RenewalRequestStatus.rejected: 'rejected',
};

_RenewalRequestMember _$RenewalRequestMemberFromJson(
  Map<String, dynamic> json,
) => _RenewalRequestMember(
  id: json['id'] as String,
  fullName: json['full_name'] as String,
  memberCode: json['member_code'] as String,
  phone: json['phone'] as String,
  currentPlanName: json['current_plan_name'] as String?,
  membershipEndDate: const NullablePlainDateConverter().fromJson(
    json['membership_end_date'] as String?,
  ),
  daysToExpiry: (json['days_to_expiry'] as num?)?.toInt(),
  homeBranchId: json['home_branch_id'] as String,
  cardNo: (json['card_no'] as num?)?.toInt(),
);

Map<String, dynamic> _$RenewalRequestMemberToJson(
  _RenewalRequestMember instance,
) => <String, dynamic>{
  'id': instance.id,
  'full_name': instance.fullName,
  'member_code': instance.memberCode,
  'phone': instance.phone,
  'current_plan_name': ?instance.currentPlanName,
  'membership_end_date': ?const NullablePlainDateConverter().toJson(
    instance.membershipEndDate,
  ),
  'days_to_expiry': ?instance.daysToExpiry,
  'home_branch_id': instance.homeBranchId,
  'card_no': ?instance.cardNo,
};
