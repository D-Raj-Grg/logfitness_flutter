// Renewal requests from the public balance page, for the desk.
//
// One-for-one with the console's `lib/db/renewal-requests.ts`: same function
// names, same reads, same RPC and parameters. Closing a request goes through
// `handle_renewal_request` (security definer, desk and up, branch-scoped),
// never a direct update -- staff have no write policy on the table.
//
// RLS is the tenant boundary; no client-side `org_id` filter appears here.
// `branchIds` is the branch picker, not a permission: null means every branch
// RLS already allows.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/data/requests/renewal_request.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'renewal_requests_repository.g.dart';

class RenewalRequestsRepository {
  const RenewalRequestsRepository(this._client);

  final SupabaseClient _client;

  /// Everyone waiting, newest ask first.
  ///
  /// The member half is a second read of `member_overview` keyed by member
  /// id: the table cannot embed a view. A request whose member falls outside
  /// [branchIds] is not listed; one whose member could not be read at all is
  /// still listed, with a null member.
  Future<List<PendingRenewalRequest>> listPendingRenewalRequests({
    List<String>? branchIds,
  }) {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from('renewal_requests')
          .select('*')
          .eq('status', RenewalRequestStatus.pending.toDb())
          .order('last_requested_at', ascending: false);
      final List<RenewalRequest> requests = rows
          .map(RenewalRequest.fromJson)
          .toList(growable: false);
      if (requests.isEmpty) return const <PendingRenewalRequest>[];

      PostgrestFilterBuilder<PostgrestList> overview = _client
          .from('member_overview')
          .select(renewalRequestMemberColumns)
          .inFilter(
            'id',
            requests.map((RenewalRequest r) => r.memberId).toSet().toList(),
          );
      if (branchIds != null) {
        overview = overview.inFilter('home_branch_id', branchIds);
      }
      final Map<String, RenewalRequestMember> members =
          <String, RenewalRequestMember>{
            for (final Map<String, dynamic> row in await overview)
              row['id'] as String: RenewalRequestMember.fromJson(row),
          };

      return requests
          .where(
            (RenewalRequest r) =>
                branchIds == null || members.containsKey(r.memberId),
          )
          .map(
            (RenewalRequest r) =>
                PendingRenewalRequest(request: r, member: members[r.memberId]),
          )
          .toList(growable: false);
    });
  }

  /// How many are waiting, with the same branch filter as the list, so the
  /// badge agrees with the list it points at.
  Future<int> countPendingRenewalRequests({List<String>? branchIds}) {
    return guardFailures(() async {
      if (branchIds == null) {
        final PostgrestResponse<PostgrestList> response = await _client
            .from('renewal_requests')
            .select('id')
            .eq('status', RenewalRequestStatus.pending.toDb())
            .count(CountOption.exact);
        return response.count;
      }

      final PostgrestList pending = await _client
          .from('renewal_requests')
          .select('member_id')
          .eq('status', RenewalRequestStatus.pending.toDb());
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

  /// Every request this member has made, newest first, whatever became of it.
  Future<List<RenewalRequest>> listRenewalRequestsForMember(String memberId) {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from('renewal_requests')
          .select('*')
          .eq('member_id', memberId)
          .order('last_requested_at', ascending: false);
      return rows.map(RenewalRequest.fromJson).toList(growable: false);
    });
  }

  /// Done or rejected, by the desk. The RPC refuses `pending` and a request
  /// already closed ("This request was already done").
  Future<RenewalRequest> handleRenewalRequest(
    String id,
    RenewalRequestStatus status, {
    String? note,
  }) {
    assert(status != RenewalRequestStatus.pending, 'A request is closed');
    return guardFailures(() async {
      final String? trimmed = note?.trim();
      final dynamic row = await _client.rpc<dynamic>(
        'handle_renewal_request',
        params: rpcParams(<String, dynamic>{
          'p_request_id': id,
          'p_status': status.toDb(),
          'p_note': (trimmed == null || trimmed.isEmpty) ? null : trimmed,
        }),
      );
      return RenewalRequest.fromJson(
        Map<String, dynamic>.from(row as Map<dynamic, dynamic>),
      );
    });
  }
}

@riverpod
RenewalRequestsRepository renewalRequestsRepository(Ref ref) {
  return RenewalRequestsRepository(ref.watch(supabaseClientProvider));
}
