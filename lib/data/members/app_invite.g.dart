// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_invite.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppInvitePreview _$AppInvitePreviewFromJson(Map<String, dynamic> json) =>
    _AppInvitePreview(
      body: json['body'] as String,
      subject: json['subject'] as String?,
      link: json['link'] as String?,
      problem: json['problem'] as String?,
      to: json['to'] as String?,
      canSms: json['can_sms'] as bool,
      canEmail: json['can_email'] as bool,
      smsProblem: json['sms_problem'] as String?,
      emailProblem: json['email_problem'] as String?,
      template: json['template'] as String?,
    );

Map<String, dynamic> _$AppInvitePreviewToJson(_AppInvitePreview instance) =>
    <String, dynamic>{
      'body': instance.body,
      'subject': ?instance.subject,
      'link': ?instance.link,
      'problem': ?instance.problem,
      'to': ?instance.to,
      'can_sms': instance.canSms,
      'can_email': instance.canEmail,
      'sms_problem': ?instance.smsProblem,
      'email_problem': ?instance.emailProblem,
      'template': ?instance.template,
    };

_AppInviteBulkCount _$AppInviteBulkCountFromJson(Map<String, dynamic> json) =>
    _AppInviteBulkCount(
      eligible: (json['eligible'] as num).toInt(),
      noContact: (json['no_contact'] as num).toInt(),
      recentlyInvited: (json['recently_invited'] as num).toInt(),
      onApp: (json['on_app'] as num).toInt(),
      sampleMemberId: json['sample_member_id'] as String?,
    );

Map<String, dynamic> _$AppInviteBulkCountToJson(_AppInviteBulkCount instance) =>
    <String, dynamic>{
      'eligible': instance.eligible,
      'no_contact': instance.noContact,
      'recently_invited': instance.recentlyInvited,
      'on_app': instance.onApp,
      'sample_member_id': ?instance.sampleMemberId,
    };

_AppInviteBulkSummary _$AppInviteBulkSummaryFromJson(
  Map<String, dynamic> json,
) => _AppInviteBulkSummary(
  sent: (json['sent'] as num).toInt(),
  skipped: (json['skipped'] as num).toInt(),
  failed: (json['failed'] as num).toInt(),
  firstError: json['first_error'] as String?,
);

Map<String, dynamic> _$AppInviteBulkSummaryToJson(
  _AppInviteBulkSummary instance,
) => <String, dynamic>{
  'sent': instance.sent,
  'skipped': instance.skipped,
  'failed': instance.failed,
  'first_error': ?instance.firstError,
};
