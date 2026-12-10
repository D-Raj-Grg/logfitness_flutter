// "Send now": the owner follows an automatic message up by hand instead of
// waiting for the nightly run.
//
// Mirrors `SendNowPreview`, `SendNowResult` and `SEND_NOW_EVENTS` in
// `logfitness_saas/lib/db/notifications.ts` and
// `lib/notifications/send-now.ts`. Postgres picks the people and renders each
// message (`send_now_candidates`, migration `20261208150000_send_now.sql`);
// nothing here works out who a message applies to.
//
// Plain classes rather than freezed: these are RPC result rows, read once and
// never written back (see `notification_previews.dart`).
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

/// The automatic messages the owner can also send by hand. `SEND_NOW_EVENTS`
/// upstream, and the only four `send_now_candidates` answers.
const List<NotificationEvent> kSendNowEvents = <NotificationEvent>[
  NotificationEvent.renewalReminder,
  NotificationEvent.duesReminder,
  NotificationEvent.birthdayGreeting,
  NotificationEvent.visitorFollowUp,
];

/// `Number(raw.x ?? 0)` upstream: a count that arrives as a number or as a
/// numeric string reads the same, and anything else is zero.
int _count(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return num.tryParse(value)?.toInt() ?? 0;
  return 0;
}

/// Who "Send now" would reach, and one message worded exactly as it goes out.
class SendNowPreview {
  const SendNowPreview({
    required this.total,
    required this.recent,
    required this.noNumber,
    required this.canSend,
    this.sampleName,
    this.sampleBody,
  });

  factory SendNowPreview.fromJson(Map<String, dynamic> json) {
    return SendNowPreview(
      total: _count(json['total']),
      recent: _count(json['recent']),
      noNumber: _count(json['no_number']),
      canSend: json['can_send'] == true,
      sampleName: json['sample_name'] as String?,
      sampleBody: json['sample_body'] as String?,
    );
  }

  /// Everyone the message applies to today.
  final int total;

  /// Got the same message in the last 3 days.
  final int recent;

  /// No usable phone number: counted, never texted.
  final int noNumber;

  /// Whether a SIM or an SMS gateway is set up to send on.
  final bool canSend;

  /// A person the message would go to, and their wording rendered for them.
  /// Both null when nobody with a number matches.
  final String? sampleName;
  final String? sampleBody;

  /// How many would actually be texted. People with no usable number are
  /// counted in [total] but never texted; the recent are left out unless the
  /// owner asks for them.
  int reach({required bool includeRecent}) {
    final int left = total - (includeRecent ? 0 : recent) - noNumber;
    return left < 0 ? 0 : left;
  }
}

/// What `send_notification_now` queued.
class SendNowResult {
  const SendNowResult({
    required this.queued,
    required this.noNumber,
    required this.skippedRecent,
  });

  factory SendNowResult.fromJson(Map<String, dynamic> json) {
    return SendNowResult(
      queued: _count(json['queued']),
      noNumber: _count(json['no_number']),
      skippedRecent: _count(json['skipped_recent']),
    );
  }

  final int queued;
  final int noNumber;
  final int skippedRecent;
}

/// The arguments of `send_now_preview(p_event notification_event)`.
Map<String, dynamic> sendNowPreviewParams(NotificationEvent event) =>
    <String, dynamic>{'p_event': event.toDb()};

/// The arguments of `send_notification_now(p_event, p_include_recent default
/// false)`. The owner's choice goes on the wire even when it is the default.
Map<String, dynamic> sendNotificationNowParams(
  NotificationEvent event, {
  bool includeRecent = false,
}) => <String, dynamic>{
  'p_event': event.toDb(),
  'p_include_recent': includeRecent,
};
