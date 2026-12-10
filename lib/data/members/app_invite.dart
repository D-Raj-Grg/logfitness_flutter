// What the member-app invite RPCs take and answer, and what the members list
// reads to say who is on the app.
//
// Mirrors `logfitness_saas/lib/db/app-invite.ts` (`AppInvitePreview`,
// `AppInviteBulkCount`, `AppInviteBulkSummary`) and `lib/db/members.ts`
// (`MemberAppState`, `AppAdoption`). Backend:
// `20261210050100_app_invite.sql` (`invite_member_to_app`, `app_invite_preview`,
// the `members.app_*` columns), `20261210050700_app_invite_preview_template.sql`
// (the preview's `template`) and `20261210050800_app_invite_bulk.sql`
// (`app_invite_bulk_count`, `invite_members_to_app_bulk`).
//
// **No PIN appears anywhere in this file, and none ever will.** An invite makes
// a new PIN inside Postgres and queues a message carrying it; the app is only
// told the masked destination. The preview shows the PIN as `••••••`.
import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_invite.freezed.dart';
part 'app_invite.g.dart';

/// The link the invite carries. `page` / `ios` / `android` use the gym's own
/// saved wording; `custom` is text typed into the sheet for this one send.
/// Console: `APP_INVITE_FORMATS`.
enum AppInviteFormat {
  page('page'),
  ios('ios'),
  android('android'),
  custom('custom');

  const AppInviteFormat(this.wire);

  final String wire;
}

/// How the invite goes. A subset of `public.notification_channel` on purpose:
/// the RPCs take the enum, but the console only ever offers these two.
enum AppInviteChannel {
  sms('sms'),
  email('email');

  const AppInviteChannel(this.wire);

  final String wire;
}

/// Who a bulk invite is for. Console: `APP_INVITE_AUDIENCES`.
enum AppInviteAudience {
  /// Active members who have never signed in to the app.
  notOnApp('not_on_app'),

  /// Every active member; the ones already on the app get a new PIN.
  allActive('all_active');

  const AppInviteAudience(this.wire);

  final String wire;
}

/// What `app_invite_preview()` answers: the invite as the member would read it,
/// with the PIN shown as `••••••`, plus which channels can carry it and why not.
@freezed
abstract class AppInvitePreview with _$AppInvitePreview {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory AppInvitePreview({
    required String body,
    String? subject,
    String? link,

    /// Why this text cannot go yet (a link not set up, text too long), or
    /// null. A non-null value blocks Send.
    String? problem,

    /// The masked destination for the chosen channel ("98413xxxxx",
    /// "r***@x.com").
    String? to,
    required bool canSms,
    required bool canEmail,
    String? smsProblem,
    String? emailProblem,

    /// The gym's raw "Download page" wording, placeholders intact, so Custom
    /// can start from it. Null when the gym has none.
    String? template,
  }) = _AppInvitePreview;

  factory AppInvitePreview.fromJson(Map<String, dynamic> json) =>
      _$AppInvitePreviewFromJson(json);
}

/// What `app_invite_bulk_count()` answers: how many members a bulk invite
/// would reach, and why the others are left out.
@freezed
abstract class AppInviteBulkCount with _$AppInviteBulkCount {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory AppInviteBulkCount({
    /// Members who would get an invite.
    required int eligible,

    /// Skipped: no mobile (or no email) on file for the chosen channel.
    required int noContact,

    /// Skipped: invited in the last seven days.
    required int recentlyInvited,

    /// Already signed in. Excluded for `not_on_app`; for `all_active` they are
    /// inside [eligible] and their PIN changes.
    required int onApp,

    /// One eligible member to render the preview with, or null.
    String? sampleMemberId,
  }) = _AppInviteBulkCount;

  factory AppInviteBulkCount.fromJson(Map<String, dynamic> json) =>
      _$AppInviteBulkCountFromJson(json);
}

/// What `invite_members_to_app_bulk()` answers. Counts only, never a PIN.
@freezed
abstract class AppInviteBulkSummary with _$AppInviteBulkSummary {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory AppInviteBulkSummary({
    required int sent,
    required int skipped,
    required int failed,

    /// The first failure's sentence, when any failed.
    String? firstError,
  }) = _AppInviteBulkSummary;

  factory AppInviteBulkSummary.fromJson(Map<String, dynamic> json) =>
      _$AppInviteBulkSummaryFromJson(json);
}

/// One member's invite and sign-in instants. Console: `MemberAppState`.
/// Read straight off `members`; a plain class because it never crosses the wire
/// as a unit.
@immutable
class MemberAppState {
  const MemberAppState({this.invitedAt, this.firstLoginAt, this.lastLoginAt});

  factory MemberAppState.fromRow(Map<String, dynamic> row) => MemberAppState(
    invitedAt: _instant(row['app_invited_at']),
    firstLoginAt: _instant(row['app_first_login_at']),
    lastLoginAt: _instant(row['app_last_login_at']),
  );

  final DateTime? invitedAt;
  final DateTime? firstLoginAt;
  final DateTime? lastLoginAt;

  /// Signed in at least once. What the "On app" chip means.
  bool get isOnApp => firstLoginAt != null;

  /// Invited and not signed in yet. What the "Invited" chip means.
  bool get isInvited => firstLoginAt == null && invitedAt != null;

  static DateTime? _instant(Object? value) =>
      value is String ? DateTime.parse(value) : null;
}

/// Active members split by app state. Console: `AppAdoption`.
@immutable
class AppAdoption {
  const AppAdoption({
    required this.signedIn,
    required this.invitedWaiting,
    required this.notInvited,
  });

  final int signedIn;
  final int invitedWaiting;
  final int notInvited;
}
