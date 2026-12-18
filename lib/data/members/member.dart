// Mirrors `public.members`. See
// `logfitness_saas/supabase/migrations/20260905120100_members.sql`, plus
// `20260905150100_member_app_auth.sql` (invite columns),
// `20260907120000_member_archive.sql` (archive columns) and
// `20260909140000_notification_schema.sql` (`notifications_opt_out`) and
// `20261210050100_app_invite.sql` (`app_invited_at`, `app_invited_via`,
// `app_first_login_at`, `app_last_login_at`) and
// `20261218150100_split_payment_methods.sql` (`profession`, `blood_group`).
//
// Verified field-for-field against the live schema on 2026-09-09.
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';

part 'member.freezed.dart';
part 'member.g.dart';

@freezed
abstract class Member with _$Member {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory Member({
    required String id,
    required String orgId,
    required String homeBranchId,
    String? authUserId,
    required String memberCode,
    required String fullName,
    required String phone,
    String? email,
    // `date`, not `timestamptz` -- see plain_date.dart.
    @NullablePlainDateConverter() DateTime? dateOfBirth,
    MemberGender? gender,
    String? address,
    String? photoPath,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? notes,
    // Optional, plain text with check constraints, not enums: profession is
    // 1-80 trimmed characters, blood group one of `kBloodGroups`
    // (domain/validation/member_details.dart).
    String? profession,
    String? bloodGroup,
    // Trigger-derived in Postgres (see the `members_left_on_requires_left_status`
    // constraint and the status trigger upstream). The app reads this field
    // and never writes it.
    required MemberStatus status,
    @PlainDateConverter() required DateTime joinedOn,
    @NullablePlainDateConverter() DateTime? leftOn,
    String? leftReason,
    // Member-app invitation. Set by `invite_member` / `link_member_account`;
    // the app reads these to say whether an invite is outstanding.
    String? invitedBy,
    DateTime? invitedAt,
    DateTime? acceptedAt,
    // Member-app PIN invite (`invite_member_to_app`) and sign-in. `app_invited_*`
    // is stamped when staff send an invite; the two login instants when the
    // member signs in with the PIN. `appInvitedVia` is `sms` or `email`. These
    // are what "Mobile app" on the profile and the list's "On app" / "Invited"
    // chips read.
    DateTime? appInvitedAt,
    String? appInvitedVia,
    DateTime? appFirstLoginAt,
    DateTime? appLastLoginAt,
    // Archive. A member with `archived_at` set is hidden from the working
    // list -- a staff search that ignores this column shows people the desk
    // has deliberately put away.
    DateTime? archivedAt,
    String? archivedReason,
    String? archivedBy,
    // Consent. Every notification enqueue job checks this before sending.
    @Default(false) bool notificationsOptOut,
    String? createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _Member;

  const Member._();

  factory Member.fromJson(Map<String, dynamic> json) => _$MemberFromJson(json);

  /// True when the desk has archived this member. Archived members stay
  /// readable (nothing financial is deleted) but are excluded from the
  /// working list unless explicitly asked for.
  bool get isArchived => archivedAt != null;

  /// When the member-app invitation now outstanding was sent, or null when
  /// there is none: sent, and the member has neither signed in to the app
  /// (`app_first_login_at`) nor linked an account the old email way
  /// (`accepted_at`).
  ///
  /// `app_invited_at` is what `invite_member_to_app` writes; `invited_at` is
  /// the legacy email link's column, kept as the fallback for members invited
  /// that way before the app moved to PIN login.
  DateTime? get pendingInviteAt => appFirstLoginAt == null && acceptedAt == null
      ? (appInvitedAt ?? invitedAt)
      : null;

  /// True when a member-app invitation is outstanding.
  bool get hasPendingInvite => pendingInviteAt != null;
}
