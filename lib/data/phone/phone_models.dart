// The shapes the Phone screen reads: SMS conversations and threads on the gym
// SIM, the call log, and the opt-out list.
//
// Mirrors `logfitness_saas/lib/db/phone.ts` type for type. The conversation,
// thread, unread-count and send shapes are the `jsonb` that the staff RPCs of
// `20261206130300_sim_phone_staff_rpcs.sql` return (`phone_conversations`,
// `phone_thread`, `phone_unread_counts`, `phone_send`); the call and opt-out
// shapes are rows of `sim_calls` and `sms_opt_outs`
// (`20261206130100_sim_phone_schema.sql`), read straight from their tables
// under the same owner-and-manager RLS rule.
//
// Columns this screen cannot use are not modelled, on purpose and stated here
// because json_serializable drops an unknown key silently and throws on a
// missing one: `sim_calls.org_id`, `device_id`, `seen_by` and `created_at`.
//
// Enums that are plain `text` columns with a check constraint upstream
// (`delivery_status`, `keyword`) read an unrecognised value as null rather than
// failing -- a newer server must not turn a whole thread into "Something went
// wrong" over a tick mark.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'phone_models.freezed.dart';
part 'phone_models.g.dart';

/// Whether the network has confirmed an outbound SMS reached the phone.
/// `notification_messages.delivery_status`; null means no report was asked for.
enum PhoneDeliveryStatus {
  @JsonValue('pending')
  pending,
  @JsonValue('delivered')
  delivered,
  @JsonValue('failed')
  failed,
}

/// The one-word replies the SIM acts on: STOP opts a number out of offers,
/// START brings it back. `sms_inbound.keyword`.
enum PhoneKeyword {
  @JsonValue('stop')
  stop,
  @JsonValue('start')
  start,
}

/// Which way a conversation's last message went. The wire says `in` and `out`.
enum PhoneDirection {
  @JsonValue('in')
  inbound,
  @JsonValue('out')
  outbound,
}

/// One row of the conversation list: a number, who it belongs to, and the last
/// thing said.
@freezed
abstract class PhoneConversation with _$PhoneConversation {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PhoneConversation({
    /// The thread key. A Nepali mobile as 98XXXXXXXX, or -- for a sender the
    /// SIM could not read as a number -- a short code or a sender name that
    /// starts with a letter.
    required String msisdn,
    String? memberId,
    String? memberName,
    String? visitorId,
    String? visitorName,
    required DateTime lastAt,

    /// The first 160 characters of the last message; the RPC truncates.
    required String lastBody,
    required PhoneDirection lastDir,
    String? lastStatus,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    PhoneDeliveryStatus? lastDelivery,

    /// Inbound messages nobody has opened yet.
    required int unread,
  }) = _PhoneConversation;

  const PhoneConversation._();

  factory PhoneConversation.fromJson(Map<String, dynamic> json) =>
      _$PhoneConversationFromJson(json);

  /// The member's name, else the walk-in's, else null -- the caller falls back
  /// to the formatted number.
  String? get displayName => memberName ?? visitorName;
}

/// One message in a thread, oldest first. Two shapes under one key: what the
/// number sent the gym (`in`) and what the gym sent it (`out`, which includes
/// reminders and receipts, not only what a person typed here).
@Freezed(unionKey: 'dir')
sealed class PhoneMessage with _$PhoneMessage {
  @FreezedUnionValue('in')
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PhoneMessage.inbound({
    required String id,
    required String body,
    required DateTime at,

    /// SMS parts it arrived in.
    required int parts,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    PhoneKeyword? keyword,
    required bool read,
  }) = PhoneInboundMessage;

  @FreezedUnionValue('out')
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PhoneMessage.outbound({
    required String id,
    required String body,

    /// When it was written (`created_at`), which is what orders the thread.
    required DateTime at,
    DateTime? sentAt,
    required NotificationStatus status,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    PhoneDeliveryStatus? deliveryStatus,
    DateTime? deliveredAt,

    /// `sim` or `gateway`; null until a route was chosen.
    String? route,
    String? provider,

    /// Why it was sent. A reason a newer server knows reads as `unknown`.
    @JsonKey(unknownEnumValue: NotificationEvent.unknown)
    required NotificationEvent event,
    String? lastError,
  }) = PhoneOutboundMessage;

  factory PhoneMessage.fromJson(Map<String, dynamic> json) =>
      _$PhoneMessageFromJson(json);
}

/// The member a thread's number belongs to.
@freezed
abstract class PhoneThreadMember with _$PhoneThreadMember {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PhoneThreadMember({
    required String id,
    required String name,
    String? code,
  }) = _PhoneThreadMember;

  factory PhoneThreadMember.fromJson(Map<String, dynamic> json) =>
      _$PhoneThreadMemberFromJson(json);
}

/// The walk-in a thread's number belongs to.
@freezed
abstract class PhoneThreadVisitor with _$PhoneThreadVisitor {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PhoneThreadVisitor({required String id, required String name}) =
      _PhoneThreadVisitor;

  factory PhoneThreadVisitor.fromJson(Map<String, dynamic> json) =>
      _$PhoneThreadVisitorFromJson(json);
}

/// Every SMS to and from one number, and who the number is.
@freezed
abstract class PhoneThread with _$PhoneThread {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PhoneThread({
    required String msisdn,
    PhoneThreadMember? member,
    PhoneThreadVisitor? visitor,

    /// Texted STOP, or was added by the owner: no offers, reminders still go.
    required bool optedOut,
    required List<PhoneMessage> messages,
  }) = _PhoneThread;

  const PhoneThread._();

  factory PhoneThread.fromJson(Map<String, dynamic> json) =>
      _$PhoneThreadFromJson(json);

  /// The member's name, else the walk-in's, else null.
  String? get displayName => member?.name ?? visitor?.name;

  /// Inbound messages nobody has opened yet. What opening the thread clears.
  int get unreadCount => messages
      .whereType<PhoneInboundMessage>()
      .where((PhoneInboundMessage message) => !message.read)
      .length;

  /// Outbound messages still on their way: not yet sent, or sent and waiting
  /// for the network's delivery report. The console's `LiveRefresh` is shown
  /// while this is above zero.
  int get waitingCount => messages
      .whereType<PhoneOutboundMessage>()
      .where(
        (PhoneOutboundMessage message) =>
            message.status == NotificationStatus.queued ||
            message.status == NotificationStatus.sending ||
            (message.status == NotificationStatus.sent &&
                message.deliveryStatus == PhoneDeliveryStatus.pending),
      )
      .length;
}

/// Unread SMS and unseen calls, for the menu badge and the tab counts.
@immutable
class PhoneUnreadCounts {
  const PhoneUnreadCounts({required this.sms, required this.calls});

  /// Reads `phone_unread_counts`. A missing or null key is zero, exactly as the
  /// console's `Number(counts?.sms ?? 0)` -- a badge that cannot be read is not
  /// a reason to fail the screen it sits beside.
  factory PhoneUnreadCounts.fromJson(Object? json) {
    final Map<dynamic, dynamic> map = json is Map
        ? json
        : const <dynamic, dynamic>{};
    int read(Object? value) => value is num ? value.toInt() : 0;
    return PhoneUnreadCounts(sms: read(map['sms']), calls: read(map['calls']));
  }

  static const PhoneUnreadCounts none = PhoneUnreadCounts(sms: 0, calls: 0);

  final int sms;
  final int calls;

  /// What the Phone entry in the side menu shows.
  int get total => sms + calls;

  @override
  bool operator ==(Object other) =>
      other is PhoneUnreadCounts && other.sms == sms && other.calls == calls;

  @override
  int get hashCode => Object.hash(sms, calls);
}

/// What `phone_send` answers: the queued message, and the number it went to
/// once the database had normalised it.
@freezed
abstract class PhoneSendResult with _$PhoneSendResult {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PhoneSendResult({
    required String id,
    required String status,
    required String to,
  }) = _PhoneSendResult;

  factory PhoneSendResult.fromJson(Map<String, dynamic> json) =>
      _$PhoneSendResultFromJson(json);
}

/// One call to the gym SIM. The SIM cannot answer, so this is a log of rings.
@freezed
abstract class SimCall with _$SimCall {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory SimCall({
    required String id,

    /// Null for a hidden number.
    String? fromMsisdn,
    String? memberId,
    String? visitorId,
    required DateTime startedAt,
    DateTime? endedAt,
    required int rings,

    /// The number the operator sent it on to, when forwarding answered.
    String? forwardTo,

    /// Null until somebody opens the Calls tab.
    DateTime? seenAt,

    /// Looked up after the read, not part of the row; null when RLS hides the
    /// member (another branch's, for a manager) and the number is shown instead.
    String? memberName,
    String? visitorName,
  }) = _SimCall;

  const SimCall._();

  factory SimCall.fromJson(Map<String, dynamic> json) =>
      _$SimCallFromJson(json);

  String? get displayName => memberName ?? visitorName;
}

/// One page of the call log, newest first. [total] counts the whole log.
@immutable
class SimCallPage {
  const SimCallPage({
    required this.rows,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<SimCall> rows;
  final int total;
  final int page;
  final int pageSize;

  bool get hasMore => page * pageSize < total;
}

/// A number that gets no offers. `sms_opt_outs`.
@freezed
abstract class SmsOptOut with _$SmsOptOut {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory SmsOptOut({
    required String msisdn,

    /// `sms_stop` (they texted STOP) or `staff`.
    required String source,
    required DateTime createdAt,
  }) = _SmsOptOut;

  const SmsOptOut._();

  factory SmsOptOut.fromJson(Map<String, dynamic> json) =>
      _$SmsOptOutFromJson(json);

  /// Whether the number asked for this itself, rather than being added by hand.
  bool get textedStop => source == 'sms_stop';
}
