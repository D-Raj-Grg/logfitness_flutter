// Mirrors one `pin_reset_requests` row: a signed-out member tapped "Forgot
// your PIN?" in the LOG Fitness app, and the desk is to text them a new PIN
// or hand one over at the counter. See
// `logfitness_saas/supabase/migrations/20261209150100_pin_reset_requests.sql`.
//
// One pending row per member; asking again bumps `request_count` and
// `last_requested_at`. Any new PIN closes it by itself. The Dart counterpart of
// the console's `PinResetRequestRow` and `PendingPinResetRequest`
// (`logfitness_saas/lib/db/pin-reset-requests.ts`).
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'pin_reset_request.freezed.dart';
part 'pin_reset_request.g.dart';

@freezed
abstract class PinResetRequest with _$PinResetRequest {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PinResetRequest({
    required String id,
    required String orgId,
    required String memberId,
    required PinResetRequestStatus status,
    required int requestCount,
    required DateTime requestedAt,
    required DateTime lastRequestedAt,

    /// How it was closed: 'sms' (a new PIN was texted) or 'desk'. Null while
    /// pending and for a dismissed request.
    String? delivery,
    String? handledBy,
    DateTime? handledAt,
  }) = _PinResetRequest;

  factory PinResetRequest.fromJson(Map<String, dynamic> json) =>
      _$PinResetRequestFromJson(json);
}

/// The `member_overview` slice a pending PIN request is listed with -- the
/// renewal requests' shape minus the plan. The console's `OVERVIEW_COLUMNS`.
@freezed
abstract class PinResetRequestMember with _$PinResetRequestMember {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PinResetRequestMember({
    required String id,
    required String fullName,
    required String memberCode,
    required String phone,
    required String homeBranchId,
    int? cardNo,
  }) = _PinResetRequestMember;

  factory PinResetRequestMember.fromJson(Map<String, dynamic> json) =>
      _$PinResetRequestMemberFromJson(json);
}

/// A pending request with the member it is about; [member] is null when the
/// member could not be read, and the request is still listed.
@immutable
class PendingPinResetRequest {
  const PendingPinResetRequest({required this.request, this.member});

  final PinResetRequest request;
  final PinResetRequestMember? member;
}

/// The columns [PinResetRequestMember] reads from `member_overview`.
const String pinResetRequestMemberColumns =
    'id, full_name, member_code, phone, home_branch_id, card_no';
