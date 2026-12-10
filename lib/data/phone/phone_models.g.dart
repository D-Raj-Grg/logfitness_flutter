// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'phone_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PhoneConversation _$PhoneConversationFromJson(Map<String, dynamic> json) =>
    _PhoneConversation(
      msisdn: json['msisdn'] as String,
      memberId: json['member_id'] as String?,
      memberName: json['member_name'] as String?,
      visitorId: json['visitor_id'] as String?,
      visitorName: json['visitor_name'] as String?,
      lastAt: DateTime.parse(json['last_at'] as String),
      lastBody: json['last_body'] as String,
      lastDir: $enumDecode(_$PhoneDirectionEnumMap, json['last_dir']),
      lastStatus: json['last_status'] as String?,
      lastDelivery: $enumDecodeNullable(
        _$PhoneDeliveryStatusEnumMap,
        json['last_delivery'],
        unknownValue: JsonKey.nullForUndefinedEnumValue,
      ),
      unread: (json['unread'] as num).toInt(),
    );

Map<String, dynamic> _$PhoneConversationToJson(_PhoneConversation instance) =>
    <String, dynamic>{
      'msisdn': instance.msisdn,
      'member_id': ?instance.memberId,
      'member_name': ?instance.memberName,
      'visitor_id': ?instance.visitorId,
      'visitor_name': ?instance.visitorName,
      'last_at': instance.lastAt.toIso8601String(),
      'last_body': instance.lastBody,
      'last_dir': _$PhoneDirectionEnumMap[instance.lastDir]!,
      'last_status': ?instance.lastStatus,
      'last_delivery': ?_$PhoneDeliveryStatusEnumMap[instance.lastDelivery],
      'unread': instance.unread,
    };

const _$PhoneDirectionEnumMap = {
  PhoneDirection.inbound: 'in',
  PhoneDirection.outbound: 'out',
};

const _$PhoneDeliveryStatusEnumMap = {
  PhoneDeliveryStatus.pending: 'pending',
  PhoneDeliveryStatus.delivered: 'delivered',
  PhoneDeliveryStatus.failed: 'failed',
};

PhoneInboundMessage _$PhoneInboundMessageFromJson(Map<String, dynamic> json) =>
    PhoneInboundMessage(
      id: json['id'] as String,
      body: json['body'] as String,
      at: DateTime.parse(json['at'] as String),
      parts: (json['parts'] as num).toInt(),
      keyword: $enumDecodeNullable(
        _$PhoneKeywordEnumMap,
        json['keyword'],
        unknownValue: JsonKey.nullForUndefinedEnumValue,
      ),
      read: json['read'] as bool,
      $type: json['dir'] as String?,
    );

Map<String, dynamic> _$PhoneInboundMessageToJson(
  PhoneInboundMessage instance,
) => <String, dynamic>{
  'id': instance.id,
  'body': instance.body,
  'at': instance.at.toIso8601String(),
  'parts': instance.parts,
  'keyword': ?_$PhoneKeywordEnumMap[instance.keyword],
  'read': instance.read,
  'dir': instance.$type,
};

const _$PhoneKeywordEnumMap = {
  PhoneKeyword.stop: 'stop',
  PhoneKeyword.start: 'start',
};

PhoneOutboundMessage _$PhoneOutboundMessageFromJson(
  Map<String, dynamic> json,
) => PhoneOutboundMessage(
  id: json['id'] as String,
  body: json['body'] as String,
  at: DateTime.parse(json['at'] as String),
  sentAt: json['sent_at'] == null
      ? null
      : DateTime.parse(json['sent_at'] as String),
  status: $enumDecode(_$NotificationStatusEnumMap, json['status']),
  deliveryStatus: $enumDecodeNullable(
    _$PhoneDeliveryStatusEnumMap,
    json['delivery_status'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  deliveredAt: json['delivered_at'] == null
      ? null
      : DateTime.parse(json['delivered_at'] as String),
  route: json['route'] as String?,
  provider: json['provider'] as String?,
  event: $enumDecode(
    _$NotificationEventEnumMap,
    json['event'],
    unknownValue: NotificationEvent.unknown,
  ),
  lastError: json['last_error'] as String?,
  $type: json['dir'] as String?,
);

Map<String, dynamic> _$PhoneOutboundMessageToJson(
  PhoneOutboundMessage instance,
) => <String, dynamic>{
  'id': instance.id,
  'body': instance.body,
  'at': instance.at.toIso8601String(),
  'sent_at': ?instance.sentAt?.toIso8601String(),
  'status': _$NotificationStatusEnumMap[instance.status]!,
  'delivery_status': ?_$PhoneDeliveryStatusEnumMap[instance.deliveryStatus],
  'delivered_at': ?instance.deliveredAt?.toIso8601String(),
  'route': ?instance.route,
  'provider': ?instance.provider,
  'event': _$NotificationEventEnumMap[instance.event]!,
  'last_error': ?instance.lastError,
  'dir': instance.$type,
};

const _$NotificationStatusEnumMap = {
  NotificationStatus.queued: 'queued',
  NotificationStatus.sending: 'sending',
  NotificationStatus.sent: 'sent',
  NotificationStatus.failed: 'failed',
  NotificationStatus.cancelled: 'cancelled',
  NotificationStatus.skipped: 'skipped',
};

const _$NotificationEventEnumMap = {
  NotificationEvent.renewalReminder: 'renewal_reminder',
  NotificationEvent.duesReminder: 'dues_reminder',
  NotificationEvent.birthdayGreeting: 'birthday_greeting',
  NotificationEvent.staffInvite: 'staff_invite',
  NotificationEvent.testMessage: 'test_message',
  NotificationEvent.customMessage: 'custom_message',
  NotificationEvent.visitorWelcome: 'visitor_welcome',
  NotificationEvent.visitorFollowUp: 'visitor_follow_up',
  NotificationEvent.announcement: 'announcement',
  NotificationEvent.memberWelcome: 'member_welcome',
  NotificationEvent.paymentReceived: 'payment_received',
  NotificationEvent.duesCleared: 'dues_cleared',
  NotificationEvent.membershipRenewed: 'membership_renewed',
  NotificationEvent.pinReset: 'pin_reset',
  NotificationEvent.appInvite: 'app_invite',
  NotificationEvent.appInviteIos: 'app_invite_ios',
  NotificationEvent.appInviteAndroid: 'app_invite_android',
  NotificationEvent.unknown: 'unknown',
};

_PhoneThreadMember _$PhoneThreadMemberFromJson(Map<String, dynamic> json) =>
    _PhoneThreadMember(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String?,
    );

Map<String, dynamic> _$PhoneThreadMemberToJson(_PhoneThreadMember instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'code': ?instance.code,
    };

_PhoneThreadVisitor _$PhoneThreadVisitorFromJson(Map<String, dynamic> json) =>
    _PhoneThreadVisitor(id: json['id'] as String, name: json['name'] as String);

Map<String, dynamic> _$PhoneThreadVisitorToJson(_PhoneThreadVisitor instance) =>
    <String, dynamic>{'id': instance.id, 'name': instance.name};

_PhoneThread _$PhoneThreadFromJson(Map<String, dynamic> json) => _PhoneThread(
  msisdn: json['msisdn'] as String,
  member: json['member'] == null
      ? null
      : PhoneThreadMember.fromJson(json['member'] as Map<String, dynamic>),
  visitor: json['visitor'] == null
      ? null
      : PhoneThreadVisitor.fromJson(json['visitor'] as Map<String, dynamic>),
  optedOut: json['opted_out'] as bool,
  messages: (json['messages'] as List<dynamic>)
      .map((e) => PhoneMessage.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$PhoneThreadToJson(_PhoneThread instance) =>
    <String, dynamic>{
      'msisdn': instance.msisdn,
      'member': ?instance.member?.toJson(),
      'visitor': ?instance.visitor?.toJson(),
      'opted_out': instance.optedOut,
      'messages': instance.messages.map((e) => e.toJson()).toList(),
    };

_PhoneSendResult _$PhoneSendResultFromJson(Map<String, dynamic> json) =>
    _PhoneSendResult(
      id: json['id'] as String,
      status: json['status'] as String,
      to: json['to'] as String,
    );

Map<String, dynamic> _$PhoneSendResultToJson(_PhoneSendResult instance) =>
    <String, dynamic>{
      'id': instance.id,
      'status': instance.status,
      'to': instance.to,
    };

_SimCall _$SimCallFromJson(Map<String, dynamic> json) => _SimCall(
  id: json['id'] as String,
  fromMsisdn: json['from_msisdn'] as String?,
  memberId: json['member_id'] as String?,
  visitorId: json['visitor_id'] as String?,
  startedAt: DateTime.parse(json['started_at'] as String),
  endedAt: json['ended_at'] == null
      ? null
      : DateTime.parse(json['ended_at'] as String),
  rings: (json['rings'] as num).toInt(),
  forwardTo: json['forward_to'] as String?,
  seenAt: json['seen_at'] == null
      ? null
      : DateTime.parse(json['seen_at'] as String),
  memberName: json['member_name'] as String?,
  visitorName: json['visitor_name'] as String?,
);

Map<String, dynamic> _$SimCallToJson(_SimCall instance) => <String, dynamic>{
  'id': instance.id,
  'from_msisdn': ?instance.fromMsisdn,
  'member_id': ?instance.memberId,
  'visitor_id': ?instance.visitorId,
  'started_at': instance.startedAt.toIso8601String(),
  'ended_at': ?instance.endedAt?.toIso8601String(),
  'rings': instance.rings,
  'forward_to': ?instance.forwardTo,
  'seen_at': ?instance.seenAt?.toIso8601String(),
  'member_name': ?instance.memberName,
  'visitor_name': ?instance.visitorName,
};

_SmsOptOut _$SmsOptOutFromJson(Map<String, dynamic> json) => _SmsOptOut(
  msisdn: json['msisdn'] as String,
  source: json['source'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$SmsOptOutToJson(_SmsOptOut instance) =>
    <String, dynamic>{
      'msisdn': instance.msisdn,
      'source': instance.source,
      'created_at': instance.createdAt.toIso8601String(),
    };
