// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_holder.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CardHolder _$CardHolderFromJson(Map<String, dynamic> json) => _CardHolder(
  memberId: json['member_id'] as String,
  orgId: json['org_id'] as String,
  homeBranchId: json['home_branch_id'] as String,
  fullName: json['full_name'] as String,
  memberCode: json['member_code'] as String,
  phone: json['phone'] as String,
  memberStatus: $enumDecode(_$MemberStatusEnumMap, json['member_status']),
  cardUid: json['card_uid'] as String?,
  cardSince: json['card_since'] == null
      ? null
      : DateTime.parse(json['card_since'] as String),
  cardNo: (json['card_no'] as num?)?.toInt(),
  cardNoText: json['card_no_text'] as String?,
  cardKind: $enumDecode(_$CardHolderKindEnumMap, json['card_kind']),
);

Map<String, dynamic> _$CardHolderToJson(_CardHolder instance) =>
    <String, dynamic>{
      'member_id': instance.memberId,
      'org_id': instance.orgId,
      'home_branch_id': instance.homeBranchId,
      'full_name': instance.fullName,
      'member_code': instance.memberCode,
      'phone': instance.phone,
      'member_status': _$MemberStatusEnumMap[instance.memberStatus]!,
      'card_uid': ?instance.cardUid,
      'card_since': ?instance.cardSince?.toIso8601String(),
      'card_no': ?instance.cardNo,
      'card_no_text': ?instance.cardNoText,
      'card_kind': _$CardHolderKindEnumMap[instance.cardKind]!,
    };

const _$MemberStatusEnumMap = {
  MemberStatus.active: 'active',
  MemberStatus.expired: 'expired',
  MemberStatus.frozen: 'frozen',
  MemberStatus.left: 'left',
};

const _$CardHolderKindEnumMap = {
  CardHolderKind.printed: 'printed',
  CardHolderKind.old: 'old',
  CardHolderKind.none: 'none',
};
