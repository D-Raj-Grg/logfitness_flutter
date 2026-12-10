// "Forgot your PIN?" from the LOG Fitness app, for the desk. One-for-one with
// the console's `lib/db/pin-reset-requests.ts`.
//
// `send_member_pin_sms` issues a new PIN and queues it by SMS to the phone on
// the member's record. The PIN never comes back to the app: only the masked
// number ("98172xxxxx"). Any pending request for the member closes by itself
// (delivery 'sms', a trigger on `member_pins`).
//
// RLS is the tenant boundary; no client-side `org_id` filter appears here.
// `branchIds` is the branch picker, not a permission: null means every branch
// RLS already allows.
//
// The console's `pin_messages_waiting` read lives in its
// `lib/db/notifications.ts`, beside the delivery log it feeds, and belongs
// with this app's notifications repository for the same reason.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_request.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'pin_reset_requests_repository.g.dart';

class PinResetRequestsRepository {
  const PinResetRequestsRepository(this._client);

  final SupabaseClient _client;

  /// Everyone waiting for a PIN, newest ask first. Same shape and rules as
  /// `listPendingRenewalRequests`: a member outside [branchIds] is not
  /// listed; an unreadable member is listed with a null member.
  Future<List<PendingPinResetRequest>> listPendingPinResetRequests({
    List<String>? branchIds,
  }) {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from('pin_reset_requests')
          .select('*')
          .eq('status', PinResetRequestStatus.pending.toDb())
          .order('last_requested_at', ascending: false);
      final List<PinResetRequest> requests = rows
          .map(PinResetRequest.fromJson)
          .toList(growable: false);
      if (requests.isEmpty) return const <PendingPinResetRequest>[];

      PostgrestFilterBuilder<PostgrestList> overview = _client
          .from('member_overview')
          .select(pinResetRequestMemberColumns)
          .inFilter(
            'id',
            requests.map((PinResetRequest r) => r.memberId).toSet().toList(),
          );
      if (branchIds != null) {
        overview = overview.inFilter('home_branch_id', branchIds);
      }
      final Map<String, PinResetRequestMember> members =
          <String, PinResetRequestMember>{
            for (final Map<String, dynamic> row in await overview)
              row['id'] as String: PinResetRequestMember.fromJson(row),
          };

      return requests
          .where(
            (PinResetRequest r) =>
                branchIds == null || members.containsKey(r.memberId),
          )
          .map(
            (PinResetRequest r) =>
                PendingPinResetRequest(request: r, member: members[r.memberId]),
          )
          .toList(growable: false);
    });
  }

  /// How many are waiting, with the same branch filter as the list.
  Future<int> countPendingPinResetRequests({List<String>? branchIds}) {
    return guardFailures(() async {
      if (branchIds == null) {
        final PostgrestResponse<PostgrestList> response = await _client
            .from('pin_reset_requests')
            .select('id')
            .eq('status', PinResetRequestStatus.pending.toDb())
            .count(CountOption.exact);
        return response.count;
      }

      final PostgrestList pending = await _client
          .from('pin_reset_requests')
          .select('member_id')
          .eq('status', PinResetRequestStatus.pending.toDb());
      if (pending.isEmpty) return 0;

      final PostgrestResponse<PostgrestList> response = await _client
          .from('member_overview')
          .select('id')
          .inFilter(
            'id',
            pending
                .map((Map<String, dynamic> row) => row['member_id'] as String)
                .toSet()
                .toList(),
          )
          .inFilter('home_branch_id', branchIds)
          .count(CountOption.exact);
      return response.count;
    });
  }

  /// Dismisses a pending request (status rejected) without sending anything.
  /// `handle_pin_reset_request` raises "This request was already handled"
  /// for one already closed.
  Future<void> dismissPinResetRequest(String requestId) {
    return guardFailures(() async {
      await _client.rpc<dynamic>(
        'handle_pin_reset_request',
        params: <String, dynamic>{'p_request_id': requestId},
      );
    });
  }

  /// Texts the member a new PIN. Returns the masked number it went to.
  ///
  /// Refusals arrive as the RPC's own sentence: "This member has no mobile
  /// number to text. Give them a PIN at the desk instead." and "SMS is not
  /// set up for this gym, so a PIN cannot be texted. Give it at the desk
  /// instead."
  Future<String> sendMemberPinSms(String memberId) {
    return guardFailures(() async {
      final dynamic raw = await _client.rpc<dynamic>(
        'send_member_pin_sms',
        params: <String, dynamic>{'p_member_id': memberId},
      );
      return raw is Map ? (raw['to'] as String? ?? '') : '';
    });
  }
}

@riverpod
PinResetRequestsRepository pinResetRequestsRepository(Ref ref) {
  return PinResetRequestsRepository(ref.watch(supabaseClientProvider));
}
