// Mirrors `public.notification_messages`. See
// `logfitness_saas/supabase/migrations/20260909140000_notification_schema.sql`,
// plus `20260912094100` (`created_by`), `20260912100100` (`visitor_id`) and,
// for the SIM route, `20261206120100` (`route`, `device_id`, `sim_attempts`)
// and `20261206130100` (`delivery_status`, `delivered_at`).
//
// The outbox *and* the delivery log, one table, so there is exactly one answer
// to "was this member told". A row is rendered at **enqueue** time, not send
// time: editing a template never retroactively changes what somebody was told,
// and the body stored here is the body that went out.
//
// `delivery_status` / `delivered_at` (the SIM gateway's delivery report) have
// two readers: the delivery log's ticks (Task 2.5) and a member's "App
// activity" (Task 4.4).
//
// `request_id bigint` is on the table and is deliberately **not** on this
// model: it is the pg_net request handle the response reaper joins on, and
// nothing on a screen can do anything with it. The omission is written down
// rather than left to be noticed, because json_serializable drops an unknown
// key silently and throws on a missing one -- so an absent field is either a
// decision or a bug, and there is no way to tell them apart from the code.
//
// Three more are absent on the same terms, all SIM-route plumbing nothing on a
// screen reads: `sim_refs` and `sim_refs_done` (which message parts the modem
// has been told about, and which the network has reported on -- the log shows
// the outcome, `delivery_status`, not the bookkeeping) and
// `retry_window_started_at` (the clock `sms_give_up_hours` counts from; the
// sweep that acts on it writes the reason into `last_error`, which is shown).
//
// Every column the SIM route added is nullable or defaulted here, never
// `required`: a row from before it existed has to decode, or the whole log goes
// with it.
//
// Verified column-for-column against `logfitness_saas/lib/types/database.ts`.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'notification_message.freezed.dart';
part 'notification_message.g.dart';

@freezed
abstract class NotificationMessage with _$NotificationMessage {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory NotificationMessage({
    required String id,
    required String orgId,

    /// Null means the message was raised for the whole org rather than for a
    /// branch -- and an org-wide message belongs to everyone who can see the
    /// org, not to nobody. Every branch filter has to say so explicitly.
    String? branchId,
    String? memberId,
    String? staffId,
    String? visitorId,

    /// The broadcast this row belongs to, or null for everything else --
    /// including an announcement *test*, which is a real outbox row that
    /// belongs to no announcement because nothing has been announced yet.
    String? announcementId,
    required NotificationChannel channel,

    /// A reason this build was not taught reads as `unknown` rather than
    /// failing the row -- and with it the whole page of the log it is on.
    @JsonKey(unknownEnumValue: NotificationEvent.unknown)
    required NotificationEvent event,

    /// Resolved at send time from the org's active gateway, so a row that has
    /// not gone out yet carries none. A gateway this build was not taught reads
    /// as `unknown`; null still means "not resolved yet", and stays distinct.
    @JsonKey(unknownEnumValue: NotificationProviderKind.unknown)
    NotificationProviderKind? provider,
    required String toAddress,
    String? subject,
    required String body,
    required NotificationStatus status,
    required int attempts,
    required DateTime scheduledFor,
    required DateTime nextAttemptAt,
    int? providerStatus,
    String? providerMessageId,
    String? lastError,
    DateTime? sentAt,

    /// `sim` or `gateway`: which route the org's SMS took when a sender claimed
    /// this row. Null until then, and for every channel but SMS. Text, not an
    /// enum, in the database too (a check constraint) -- so it stays a string
    /// here rather than a type that would have to fail on a third route.
    String? route,

    /// The reader that carried a SIM-sent message. Resolve it to a name with
    /// the modem device list; null for a gateway row and for one nothing has
    /// claimed yet.
    String? deviceId,

    /// How many times the SIM tried this one. Zero for everything that never
    /// went near it.
    @Default(0) int simAttempts,

    /// The network's delivery report, for a SIM message sent with one asked
    /// for (`20261206130100_sim_phone_schema.sql`): `pending`, `delivered` or
    /// `failed`. Null when none was asked for -- a gateway row, or a SIM that
    /// has delivery reports off -- which is *not* the same as "not delivered".
    /// Read by the log's ticks and by a member's "App activity", which says
    /// "Delivered" or "Sent, phone did not receive it" off it.
    String? deliveryStatus,
    DateTime? deliveredAt,
    required String dedupeKey,

    /// The staff member who pressed Send. Null for anything a nightly sweep
    /// raised, which is how the log tells the two apart.
    String? createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _NotificationMessage;

  const NotificationMessage._();

  factory NotificationMessage.fromJson(Map<String, dynamic> json) =>
      _$NotificationMessageFromJson(json);

  /// Still moving. What the log's live refresh polls on.
  bool get isPending =>
      status == NotificationStatus.queued ||
      status == NotificationStatus.sending;

  /// `retry_notification` accepts exactly these three states -- **except** for
  /// a PIN text, which it refuses in all of them ("A PIN text cannot be sent
  /// again. Send the member a new PIN instead."): once a row is final its PIN
  /// is scrubbed from the body, so there is nothing left to send. Offering
  /// "Send again" on one would be offering a button the database turns down.
  bool get isResendable => !carriesPin && _isRetryableState;

  /// A PIN text that did not go out, where the way forward is a *new* PIN
  /// rather than this message again. What the console's row actions call
  /// `pinKind`: its button reads "Send new PIN" or "Send new invite" by
  /// [pinKind].
  bool get canSendNewPin => carriesPin && _isRetryableState;

  bool get _isRetryableState =>
      status == NotificationStatus.failed ||
      status == NotificationStatus.cancelled ||
      status == NotificationStatus.skipped;

  /// Whether the body of this message holds (or held) a PIN: Forgot PIN and
  /// the three app invites. Dart twin of `notification_carries_pin(event)` in
  /// the database and of `PIN_EVENTS` in the console's notifications table.
  bool get carriesPin => pinKind != null;

  /// `reset` for a Forgot PIN text, `invite` for any app invite, null for
  /// everything else.
  PinMessageKind? get pinKind => switch (event) {
    NotificationEvent.pinReset => PinMessageKind.reset,
    NotificationEvent.appInvite ||
    NotificationEvent.appInviteIos ||
    NotificationEvent.appInviteAndroid => PinMessageKind.invite,
    _ => null,
  };

  /// Carried (or going to be carried) by the gym's own SIM rather than a paid
  /// gateway. Either column says so: a row from before `route` existed still
  /// names `device_sim` as its provider. Mirrors the console's `ViaCell`.
  bool get isViaSim =>
      route == 'sim' || provider == NotificationProviderKind.deviceSim;

  /// The network confirmed the handset got it. Only meaningful on a row that
  /// was sent: "Send again" resets the report, and a stale one must not tick a
  /// message that is going out a second time.
  bool get isDelivered =>
      status == NotificationStatus.sent && deliveryStatus == 'delivered';

  /// The SIM handed it over and the network then reported it undeliverable.
  bool get isNotDelivered =>
      status == NotificationStatus.sent && deliveryStatus == 'failed';

  /// Handed over, and the delivery report has not come back yet.
  bool get isAwaitingDelivery =>
      status == NotificationStatus.sent && deliveryStatus == 'pending';

  /// `cancel_notification` accepts only a row that has not been claimed yet.
  bool get isCancellable => status == NotificationStatus.queued;

  /// Whether a sweep raised this rather than a person.
  bool get isAutomatic => createdBy == null;
}

/// What a PIN-carrying message was for, which is what its replacement button is
/// called: an invite gets "Send new invite", a Forgot PIN gets "Send new PIN".
enum PinMessageKind { invite, reset }
