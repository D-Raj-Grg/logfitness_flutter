// Dart mirrors of the Postgres enums defined upstream in
// `logfitness_saas/supabase/migrations/`. Values must match the database
// exactly — an unrecognised wire value must fail loudly, never fall back to
// a silent default. See PLANNING.md §5.
//
// ONE DELIBERATE EXCEPTION, owner-approved 2026-12-10: [NotificationEvent] and
// [NotificationProviderKind] carry an `unknown` member and decode anything
// they do not recognise to it. A delivery log is read to find out what
// happened, and it must not die because the server learned a new kind of
// message -- production wrote `pin_reset`, `app_invite*` and `device_sim` rows
// before this app knew them, and the strict decoder turned every one of them
// into a log that showed nothing but "Something went wrong". `unknown` is
// read-only: `toDb()` throws, and every picker leaves it out. Every other enum
// below still fails loudly.
//
// Each enum:
//   - carries a `wire` field holding the exact Postgres string;
//   - exposes `static X fromDb(String value)` that throws
//     [UnknownEnumValue] on anything the database didn't send;
//   - exposes `toDb()` returning `wire`;
//   - is annotated per-value with `@JsonValue` so json_serializable can
//     (de)serialize it directly inside generated `fromJson`/`toJson`.
import 'package:json_annotation/json_annotation.dart';

/// Thrown when a string read from Postgres does not match any known value
/// of the target enum. Never silently defaulted — see PLANNING.md §5 and
/// CLAUDE.md ("Dart enum values must match the Postgres enums exactly").
class UnknownEnumValue implements Exception {
  const UnknownEnumValue(this.enumName, this.value);

  final String enumName;
  final String value;

  @override
  String toString() =>
      'UnknownEnumValue: "$value" is not a known value of $enumName';
}

/// Mirrors `public.member_status`.
enum MemberStatus {
  @JsonValue('active')
  active('active'),
  @JsonValue('expired')
  expired('expired'),
  @JsonValue('frozen')
  frozen('frozen'),
  @JsonValue('left')
  left('left');

  const MemberStatus(this.wire);

  final String wire;

  static MemberStatus fromDb(String value) => MemberStatus.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('MemberStatus', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.member_gender`.
enum MemberGender {
  @JsonValue('male')
  male('male'),
  @JsonValue('female')
  female('female'),
  @JsonValue('other')
  other('other');

  const MemberGender(this.wire);

  final String wire;

  static MemberGender fromDb(String value) => MemberGender.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('MemberGender', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.plan_type`.
enum PlanType {
  @JsonValue('time')
  time('time'),
  @JsonValue('session_pack')
  sessionPack('session_pack');

  const PlanType(this.wire);

  final String wire;

  static PlanType fromDb(String value) => PlanType.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('PlanType', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.fee_charge_rule`.
///
/// [once] is charged on a member's first membership and shown taken back off
/// on every later one; [everySale] is charged on every sale and has nothing to
/// take off.
enum FeeChargeRule {
  @JsonValue('once')
  once('once'),
  @JsonValue('every_sale')
  everySale('every_sale');

  const FeeChargeRule(this.wire);

  final String wire;

  static FeeChargeRule fromDb(String value) => FeeChargeRule.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('FeeChargeRule', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.membership_status`.
enum MembershipStatus {
  @JsonValue('upcoming')
  upcoming('upcoming'),
  @JsonValue('active')
  active('active'),
  @JsonValue('frozen')
  frozen('frozen'),
  @JsonValue('expired')
  expired('expired'),
  @JsonValue('cancelled')
  cancelled('cancelled');

  const MembershipStatus(this.wire);

  final String wire;

  static MembershipStatus fromDb(String value) =>
      MembershipStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('MembershipStatus', value),
      );

  String toDb() => wire;
}

/// Mirrors `public.payment_method`.
enum PaymentMethod {
  @JsonValue('cash')
  cash('cash'),
  @JsonValue('esewa')
  esewa('esewa'),
  @JsonValue('khalti')
  khalti('khalti'),
  @JsonValue('fonepay')
  fonepay('fonepay'),
  @JsonValue('bank')
  bank('bank'),
  @JsonValue('card')
  card('card');

  const PaymentMethod(this.wire);

  final String wire;

  static PaymentMethod fromDb(String value) => PaymentMethod.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('PaymentMethod', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.discount_reason`. See
/// `logfitness_saas/supabase/migrations/20260910130000_discount_reason.sql`.
///
/// The sale RPCs refuse a discount without one of these
/// (`20260910130100_discount_reason_rpcs.sql`), so this is not decoration: a
/// discounted sale that does not carry a reason is rejected by the database.
enum DiscountReason {
  @JsonValue('festival')
  festival('festival'),
  @JsonValue('student')
  student('student'),
  @JsonValue('staff_referral')
  staffReferral('staff_referral'),
  @JsonValue('friend_referral')
  friendReferral('friend_referral'),
  @JsonValue('corporate')
  corporate('corporate'),
  // Added by the console on 2026-12-18 ("Asked for a discount"), ordered
  // before 'other' in the Postgres enum, so it is here too.
  @JsonValue('requested')
  requested('requested'),
  @JsonValue('other')
  other('other');

  const DiscountReason(this.wire);

  final String wire;

  static DiscountReason fromDb(String value) =>
      DiscountReason.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('DiscountReason', value),
      );

  String toDb() => wire;
}

/// Mirrors `public.payment_kind`.
enum PaymentKind {
  @JsonValue('payment')
  payment('payment'),
  @JsonValue('refund')
  refund('refund'),
  // Added 2026-09-09. `reverse_payment` has written this kind since
  // `20260907120500_payment_reversal.sql`, and this enum did not carry it, so
  // `fromDb` threw for any org that had ever reversed an entry -- taking out
  // payment history and the collection sheet, not just the reversed row. A
  // refund says cash left the drawer; a reversal says a note that was rung up
  // never arrived. They are different facts and the app has to read both.
  @JsonValue('reversal')
  reversal('reversal');

  const PaymentKind(this.wire);

  final String wire;

  static PaymentKind fromDb(String value) => PaymentKind.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('PaymentKind', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.invoice_status`.
enum InvoiceStatus {
  @JsonValue('unpaid')
  unpaid('unpaid'),
  @JsonValue('partial')
  partial('partial'),
  @JsonValue('paid')
  paid('paid'),
  @JsonValue('void')
  voided('void');

  const InvoiceStatus(this.wire);

  final String wire;

  static InvoiceStatus fromDb(String value) => InvoiceStatus.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('InvoiceStatus', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.staff_role`.
enum StaffRole {
  @JsonValue('owner')
  owner('owner'),
  @JsonValue('manager')
  manager('manager'),
  @JsonValue('front_desk')
  frontDesk('front_desk'),
  @JsonValue('trainer')
  trainer('trainer');

  const StaffRole(this.wire);

  final String wire;

  static StaffRole fromDb(String value) => StaffRole.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('StaffRole', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.visitor_kind`.
///
/// Two kinds of person walk in: one asking what a month costs, one here to
/// train for a day as a guest. See
/// `logfitness_saas/supabase/migrations/20260908110100_visitors.sql`.
enum VisitorKind {
  @JsonValue('enquiry')
  enquiry('enquiry'),
  @JsonValue('guest')
  guest('guest');

  const VisitorKind(this.wire);

  final String wire;

  static VisitorKind fromDb(String value) => VisitorKind.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('VisitorKind', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.visitor_status`.
///
/// `converted` is not settable from the app: the database's
/// `visitors_converted_shape` constraint requires the member id and the
/// timestamp to move with it, which is what `convert_visitor` is for.
enum VisitorStatus {
  @JsonValue('new')
  isNew('new'),
  @JsonValue('contacted')
  contacted('contacted'),
  @JsonValue('converted')
  converted('converted'),
  @JsonValue('lost')
  lost('lost');

  const VisitorStatus(this.wire);

  final String wire;

  static VisitorStatus fromDb(String value) => VisitorStatus.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('VisitorStatus', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.branch_status`.
///
/// A branch is deactivated, never deleted: it keeps every row it owns, and an
/// `owners delete branches` policy left over from the foundation migrations
/// was dropped upstream on 2026-09-08 so the rule is enforced by the database
/// rather than by the absence of a button.
enum BranchStatus {
  @JsonValue('active')
  active('active'),
  @JsonValue('inactive')
  inactive('inactive');

  const BranchStatus(this.wire);

  final String wire;

  static BranchStatus fromDb(String value) => BranchStatus.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => throw UnknownEnumValue('BranchStatus', value),
  );

  String toDb() => wire;
}

/// Mirrors `public.attendance_method`.
///
/// `biometric` exists in the database and has since the attendance schema
/// shipped, even though biometric hardware is out of scope for v1 -- a device
/// integration would write this value. It is carried here so a row written by
/// anything other than this app still reads.
enum AttendanceMethod {
  @JsonValue('manual')
  manual('manual'),
  @JsonValue('qr')
  qr('qr'),
  @JsonValue('card')
  card('card'),
  @JsonValue('biometric')
  biometric('biometric');

  const AttendanceMethod(this.wire);

  final String wire;

  static AttendanceMethod fromDb(String value) =>
      AttendanceMethod.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('AttendanceMethod', value),
      );

  String toDb() => wire;
}

/// Mirrors `public.notification_channel`.
enum NotificationChannel {
  @JsonValue('sms')
  sms('sms'),
  @JsonValue('viber')
  viber('viber'),
  @JsonValue('email')
  email('email');

  const NotificationChannel(this.wire);

  final String wire;

  static NotificationChannel fromDb(String value) =>
      NotificationChannel.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('NotificationChannel', value),
      );

  String toDb() => wire;
}

/// Mirrors `public.notification_event`, plus [unknown].
///
/// Seventeen values, grown in eight migrations: the five the schema shipped
/// with, `custom_message` (the desk sending a member something by hand), the
/// two visitor events, `announcement`, and the three acknowledgements from
/// `20260920100000` -- `member_welcome` on a member's first membership,
/// `payment_received` on every payment, `dues_cleared` when nothing is left
/// outstanding. `staff_invite` and `test_message` are here because the column
/// can return them -- `send_member_notification` refuses both, because neither
/// is addressed to a member.
///
/// `announcement` is the same shape of thing and is here for a sharper reason:
/// it landed upstream in `20260917100000_announcement_event.sql` while this
/// mirror still had eight values, and `NotificationMessage.event` is not
/// nullable. One broadcast sent from the console and every row of the delivery
/// log stopped parsing -- the screen read "This app is out of date with the
/// server", which was true and useless. No manual surface offers it:
/// `send_member_notification` refuses it and a broadcast is fanned out by
/// `send_announcement`, never enqueued one at a time.
///
/// The three acknowledgements are here before any gym can emit one: their
/// rules seed disabled, so the console's checkbox is what starts them, and
/// this mirror has to be in a shipped build before that checkbox is ticked.
/// They are no more manually sendable than `announcement` is -- each rides a
/// trigger on the row that causes it.
///
/// `membership_renewed` (20261011100000) is the thirteenth. `pin_reset`
/// (20261209150000) and the three app invites -- `app_invite`,
/// `app_invite_ios`, `app_invite_android` (20261210050000) -- are written by
/// the server when a PIN is reset or an invite is sent; no desk surface sends
/// one by hand, and each carries a PIN that the database scrubs once sent.
///
/// [unknown] is not a database value. It is what any wire string this build
/// has not been taught decodes to, so a log row for a future event still
/// renders (as "Other") instead of failing the page. It is never sent:
/// [toDb] throws on it, and [selectable] -- what every filter and template
/// list should iterate -- leaves it out. (A *rule* for an unknown event is
/// still listed, under "Other", as the console does.)
enum NotificationEvent {
  @JsonValue('renewal_reminder')
  renewalReminder('renewal_reminder'),
  @JsonValue('dues_reminder')
  duesReminder('dues_reminder'),
  @JsonValue('birthday_greeting')
  birthdayGreeting('birthday_greeting'),
  @JsonValue('staff_invite')
  staffInvite('staff_invite'),
  @JsonValue('test_message')
  testMessage('test_message'),
  @JsonValue('custom_message')
  customMessage('custom_message'),
  @JsonValue('visitor_welcome')
  visitorWelcome('visitor_welcome'),
  @JsonValue('visitor_follow_up')
  visitorFollowUp('visitor_follow_up'),
  @JsonValue('announcement')
  announcement('announcement'),
  @JsonValue('member_welcome')
  memberWelcome('member_welcome'),
  @JsonValue('payment_received')
  paymentReceived('payment_received'),
  @JsonValue('dues_cleared')
  duesCleared('dues_cleared'),
  @JsonValue('membership_renewed')
  membershipRenewed('membership_renewed'),
  @JsonValue('pin_reset')
  pinReset('pin_reset'),
  @JsonValue('app_invite')
  appInvite('app_invite'),
  @JsonValue('app_invite_ios')
  appInviteIos('app_invite_ios'),
  @JsonValue('app_invite_android')
  appInviteAndroid('app_invite_android'),
  @JsonValue('unknown')
  unknown('unknown');

  const NotificationEvent(this.wire);

  final String wire;

  /// Every real value, in declared order: [values] without [unknown]. What a
  /// picker or a list of reasons iterates, so the stand-in can never be chosen.
  static final List<NotificationEvent> selectable =
      List<NotificationEvent>.unmodifiable(
        values.where((NotificationEvent e) => e != unknown),
      );

  /// Never throws: a string this build does not know is [unknown]. The one
  /// exception to PLANNING.md §5; see this file's header.
  static NotificationEvent fromDb(String value) => values.firstWhere(
    (NotificationEvent e) => e.wire == value,
    orElse: () => unknown,
  );

  /// Throws [StateError] on [unknown]: it stands for a value this build cannot
  /// name, so there is nothing true to send.
  String toDb() {
    if (this == unknown) {
      throw StateError(
        'NotificationEvent.unknown stands for a value this build cannot name '
        'and is never sent to the server.',
      );
    }
    return wire;
  }
}

/// Mirrors `public.notification_provider` -- the *gateway*, not the row --
/// plus [unknown].
///
/// Named `...Kind` because `NotificationProvider` is the table's row model and
/// Postgres lets an enum and a table share a name where Dart does not.
///
/// `logOnly` is carried because the column can return it, but it is
/// deliberately absent from the gateway picker, exactly as it is absent from
/// the console's `CHOICES`: it is a development sink, not something an owner
/// should be able to select and then wonder why nothing arrives.
///
/// `deviceSim` (20261206120000) is what a message sent from a gym's own phone
/// carries in `notification_messages.provider`. It is read-only here for the
/// same reason as `logOnly` and a sharper one: it is not a gateway account at
/// all, and the SIM is set up from the console.
///
/// [unknown] is not a database value. It is what any gateway name this build
/// has not been taught decodes to, so the log row still renders. [toDb] throws
/// on it and the gateway picker has no entry for it.
enum NotificationProviderKind {
  @JsonValue('sparrow_sms')
  sparrowSms('sparrow_sms'),
  @JsonValue('aakash_sms')
  aakashSms('aakash_sms'),
  @JsonValue('smspasal_sms')
  smspasalSms('smspasal_sms'),
  @JsonValue('viber_business')
  viberBusiness('viber_business'),
  @JsonValue('resend_email')
  resendEmail('resend_email'),
  @JsonValue('custom_http')
  customHttp('custom_http'),
  @JsonValue('log_only')
  logOnly('log_only'),
  @JsonValue('device_sim')
  deviceSim('device_sim'),
  @JsonValue('unknown')
  unknown('unknown');

  const NotificationProviderKind(this.wire);

  final String wire;

  /// Never throws: a string this build does not know is [unknown]. The one
  /// exception to PLANNING.md §5; see this file's header.
  static NotificationProviderKind fromDb(String value) => values.firstWhere(
    (NotificationProviderKind e) => e.wire == value,
    orElse: () => unknown,
  );

  /// Throws [StateError] on [unknown]: it stands for a gateway this build
  /// cannot name, so there is nothing true to send.
  String toDb() {
    if (this == unknown) {
      throw StateError(
        'NotificationProviderKind.unknown stands for a gateway this build '
        'cannot name and is never sent to the server.',
      );
    }
    return wire;
  }
}

/// Mirrors `public.notification_status`.
///
/// `skipped` is not a failure. It means the gym deliberately did not send: no
/// gateway on that channel, no token, an opted-out member, or a number that
/// cannot be delivered to. Every surface that colours a status has to say so.
enum NotificationStatus {
  @JsonValue('queued')
  queued('queued'),
  @JsonValue('sending')
  sending('sending'),
  @JsonValue('sent')
  sent('sent'),
  @JsonValue('failed')
  failed('failed'),
  @JsonValue('cancelled')
  cancelled('cancelled'),
  @JsonValue('skipped')
  skipped('skipped');

  const NotificationStatus(this.wire);

  final String wire;

  static NotificationStatus fromDb(String value) =>
      NotificationStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('NotificationStatus', value),
      );

  String toDb() => wire;
}

/// Mirrors `public.announcement_audience`.
///
/// Who a broadcast is addressed to. `both` is both groups of people, not both
/// rows: a walk-in whose number is also a member's is texted once, as the
/// member, because that is the wording meant for somebody who already pays.
enum AnnouncementAudience {
  @JsonValue('members')
  members('members'),
  @JsonValue('visitors')
  visitors('visitors'),
  @JsonValue('both')
  both('both');

  const AnnouncementAudience(this.wire);

  final String wire;

  static AnnouncementAudience fromDb(String value) =>
      AnnouncementAudience.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('AnnouncementAudience', value),
      );

  String toDb() => wire;
}

/// Mirrors `public.announcement_status`.
///
/// What was *asked for*, and it never moves again except to `cancelled`. It is
/// not what the announcements list renders: that reads `announcement_overview`
/// `state`, which is derived from the outbox and knows the difference between a
/// send that is still going and one that has finished. The two part company the
/// moment a scheduled hour passes -- see [AnnouncementState].
enum AnnouncementStatus {
  @JsonValue('scheduled')
  scheduled('scheduled'),
  @JsonValue('sending')
  sending('sending'),
  @JsonValue('cancelled')
  cancelled('cancelled');

  const AnnouncementStatus(this.wire);

  final String wire;

  static AnnouncementStatus fromDb(String value) =>
      AnnouncementStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('AnnouncementStatus', value),
      );

  String toDb() => wire;
}

/// Mirrors `public.card_stock_status`.
///
/// Only the three states a printed card can be *put into*. "Assigned" is never
/// stored: whether a card is in somebody's hand is derived from the live
/// `member_cards` / `staff_cards` row for its chip, so taking a card back
/// frees the stock with no second write to forget. The list's "Assigned"
/// badge is `CardStockEffectiveStatus`, which is not this enum.
enum CardStockStatus {
  @JsonValue('free')
  free('free'),
  @JsonValue('lost')
  lost('lost'),
  @JsonValue('retired')
  retired('retired');

  const CardStockStatus(this.wire);

  final String wire;

  static CardStockStatus fromDb(String value) =>
      CardStockStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('CardStockStatus', value),
      );

  String toDb() => wire;
}

/// Mirrors `public.renewal_request_status` (20261108100100).
///
/// A request opens `pending`; the desk closes it `done` or `rejected` through
/// `handle_renewal_request`, and renewing the member closes it `done` by
/// itself (a trigger on `memberships`). The RPC refuses `pending` as a target.
enum RenewalRequestStatus {
  @JsonValue('pending')
  pending('pending'),
  @JsonValue('done')
  done('done'),
  @JsonValue('rejected')
  rejected('rejected');

  const RenewalRequestStatus(this.wire);

  final String wire;

  static RenewalRequestStatus fromDb(String value) =>
      RenewalRequestStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('RenewalRequestStatus', value),
      );

  String toDb() => wire;
}

/// Mirrors `public.pin_reset_request_status` (20261209150100).
///
/// A "Forgot your PIN?" request opens `pending`. Any new PIN for the member
/// closes it `done` (a trigger on `member_pins`, with `delivery` 'sms' or
/// 'desk'); the desk's Dismiss closes it `rejected` (`handle_pin_reset_request`).
enum PinResetRequestStatus {
  @JsonValue('pending')
  pending('pending'),
  @JsonValue('done')
  done('done'),
  @JsonValue('rejected')
  rejected('rejected');

  const PinResetRequestStatus(this.wire);

  final String wire;

  static PinResetRequestStatus fromDb(String value) =>
      PinResetRequestStatus.values.firstWhere(
        (e) => e.wire == value,
        orElse: () => throw UnknownEnumValue('PinResetRequestStatus', value),
      );

  String toDb() => wire;
}
