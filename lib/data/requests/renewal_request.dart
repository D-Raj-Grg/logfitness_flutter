// Mirrors one `renewal_requests` row: a member tapped "Request renewal" on the
// public card balance page, and the desk is to call them and renew at the
// counter. See
// `logfitness_saas/supabase/migrations/20261108100100_renewal_requests.sql`.
//
// One pending row per member (partial unique index): asking again bumps
// `request_count` and `last_requested_at` on the same row. Renewing the member
// closes it by itself; `handle_renewal_request` is the desk's other way out.
//
// The Dart counterpart of the console's `RenewalRequestRow` and
// `PendingRenewalRequest` (`logfitness_saas/lib/db/renewal-requests.ts`).
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';

part 'renewal_request.freezed.dart';
part 'renewal_request.g.dart';

@freezed
abstract class RenewalRequest with _$RenewalRequest {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory RenewalRequest({
    required String id,
    required String orgId,
    required String memberId,

    /// What the member typed on the balance page. Not necessarily the phone
    /// on their record -- that difference is the "Typed on the page" line.
    String? phone,

    /// The member's own note from the balance page.
    String? note,
    required RenewalRequestStatus status,
    required int requestCount,
    required DateTime requestedAt,
    required DateTime lastRequestedAt,
    String? handledBy,
    DateTime? handledAt,

    /// The desk's note on closing it. Never shown to the member.
    String? handledNote,
  }) = _RenewalRequest;

  factory RenewalRequest.fromJson(Map<String, dynamic> json) =>
      _$RenewalRequestFromJson(json);
}

/// The `member_overview` slice a pending request is listed with: the phone on
/// the record beside the one typed on the page, and the plan the request is
/// asking to extend. The console's `OVERVIEW_COLUMNS`, column for column.
@freezed
abstract class RenewalRequestMember with _$RenewalRequestMember {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory RenewalRequestMember({
    required String id,
    required String fullName,
    required String memberCode,
    required String phone,
    String? currentPlanName,
    @NullablePlainDateConverter() DateTime? membershipEndDate,

    /// Against the org's today, by the view. Never recomputed here.
    int? daysToExpiry,
    required String homeBranchId,

    /// The printed card number, when the member holds a card from stock.
    int? cardNo,
  }) = _RenewalRequestMember;

  factory RenewalRequestMember.fromJson(Map<String, dynamic> json) =>
      _$RenewalRequestMemberFromJson(json);
}

/// A pending request with the member it is about. [member] is null when the
/// member row could not be read: the request is still listed, so a waiting
/// member is never silently dropped (the console's rule).
@immutable
class PendingRenewalRequest {
  const PendingRenewalRequest({required this.request, this.member});

  final RenewalRequest request;
  final RenewalRequestMember? member;
}

/// The columns [RenewalRequestMember] reads from `member_overview`.
const String renewalRequestMemberColumns =
    'id, full_name, member_code, phone, current_plan_name, '
    'membership_end_date, days_to_expiry, home_branch_id, card_no';
