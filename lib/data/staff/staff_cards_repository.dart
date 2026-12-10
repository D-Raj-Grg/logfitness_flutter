// Staff door cards. Mirrors `logfitness_saas/lib/db/staff-cards.ts`.
//
// Writes go through `assign_staff_card` and `revoke_staff_card` (security
// invoker, so RLS still decides), never a direct insert or update: assigning
// may revoke a replaced card and clears the matching unassigned scans in the
// same transaction. The RPCs also enforce who may card whom -- an owner
// anyone, a manager only front desk and trainers at their own branches -- and
// refuse a person who is not active. Their `42501` sentences ("You cannot
// give that person a card") reach the screen as written (`guardStaffWrite`).
//
// The enrolment inbox is not here: the sheet reuses the member side's
// `unassignedCardScansProvider`. The console's
// `listUnassignedCardScansForStaff` additionally drops UIDs already live for
// someone; this app does not, and the RPC refuses such a card with its own
// sentence ("That card is already assigned to a member").
//
// RLS is the tenant boundary; no client-side `org_id` filter appears here.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/data/staff/staff_card.dart';
import 'package:logfitness_flutter/data/staff/staff_repository.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'staff_cards_repository.g.dart';

class StaffCardsRepository {
  const StaffCardsRepository(this._client);

  final SupabaseClient _client;

  /// Every card this staff member has held, newest first, as
  /// `listStaffCards`. The live one has no `revoked_at`; at most one exists.
  Future<List<StaffCard>> listStaffCards(String staffId) {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from('staff_cards')
          .select('*, assigner:staff!staff_cards_assigned_by_fkey(full_name)')
          .eq('staff_id', staffId)
          .order('assigned_at', ascending: false);
      return rows.map(StaffCard.fromJson).toList(growable: false);
    });
  }

  /// Hands [cardUid] to the staff member, as `assignStaffCard`. With
  /// [replace] a card they already hold is revoked as replaced; without it
  /// the RPC refuses.
  Future<StaffCard> assignStaffCard({
    required String staffId,
    required String cardUid,
    bool replace = false,
  }) {
    return guardStaffWrite(() async {
      final dynamic row = await _client.rpc<dynamic>(
        'assign_staff_card',
        params: <String, dynamic>{
          'p_staff_id': staffId,
          'p_card_uid': cardUid,
          'p_replace': replace,
        },
      );
      return StaffCard.fromJson(
        Map<String, dynamic>.from(row as Map<dynamic, dynamic>),
      );
    });
  }

  /// Revokes their live card, as `revokeStaffCard`. [reason] is required by
  /// the RPC and the table's check constraint.
  Future<void> revokeStaffCard({
    required String staffId,
    required String reason,
  }) {
    return guardStaffWrite(() async {
      await _client.rpc<dynamic>(
        'revoke_staff_card',
        params: <String, dynamic>{'p_staff_id': staffId, 'p_reason': reason},
      );
    });
  }
}

@riverpod
StaffCardsRepository staffCardsRepository(Ref ref) {
  return StaffCardsRepository(ref.watch(supabaseClientProvider));
}
