// Staff administration: who can sign in, with what role, at which branches.
//
// Mirrors `logfitness_saas/lib/db/staff.ts` (`listStaff`, `getStaff`) and the
// database half of `app/(app)/staff/actions.ts` (`inviteStaff`,
// `setStaffStatus`, `updateStaffAssignment`). Those actions are plain writes
// on `staff`, not RPCs, so the writes are here with the same columns the
// console sends; the rules around them (role ceiling, self checks, success
// sentences) live in `staff_admin_controller.dart`, as they live in the
// actions upstream.
//
// RLS decides everything: "staff read colleagues in their org" (every staff
// role reads every row of its own org), "owners and managers invite staff"
// and "staff update permitted rows". No `org_id` filter here is security;
// the one `org_id` written is the insert's own column, which the insert
// policy checks against the caller.
//
// `auth_user_id` is never written: a pending migration makes it
// unwritable from clients, and every legitimate writer is a SECURITY DEFINER
// function. It is read once, to tell a linked row from an unlinked one.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'staff_repository.g.dart';

/// What `setStaffStatus` needs to know about the row before writing it.
typedef StaffStatusTarget = ({StaffRole role, bool linked});

class StaffRepository {
  const StaffRepository(this._client);

  final SupabaseClient _client;

  static const String _table = 'staff';

  /// Everyone on the team, ordered by role then name, as `listStaff`.
  Future<List<StaffMember>> listStaff() {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from(_table)
          .select(
            'id, full_name, email, phone, role, branch_ids, status, accepted_at',
          )
          .order('role')
          .order('full_name');
      return rows.map(StaffMember.fromJson).toList(growable: false);
    });
  }

  /// One staff member for their own screen, as `getStaff`. `null` when there
  /// is no such row (or RLS hides it).
  ///
  /// RLS lets every staff role read every staff row in the org, so the caller
  /// still decides who may look -- the detail screen checks role and branch
  /// overlap, as the console page does.
  Future<StaffMember?> getStaff(String id) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from(_table)
          .select(
            'id, full_name, email, phone, role, branch_ids, status, '
            'invited_at, accepted_at, created_at',
          )
          .eq('id', id)
          .maybeSingle();
      return row == null ? null : StaffMember.fromJson(row);
    });
  }

  /// Inserts the invitation row and returns its id.
  ///
  /// The columns are exactly the console's insert: `status` is `invited` and
  /// `invited_by` is the caller. [orgId] is the caller's own org; the insert
  /// policy refuses any other independently.
  Future<String> inviteStaff({
    required String orgId,
    required String fullName,
    required String email,
    String? phone,
    required StaffRole role,
    required List<String> branchIds,
    required String invitedBy,
  }) {
    return guardFailures(() async {
      final Map<String, dynamic> row = await _client
          .from(_table)
          .insert(<String, dynamic>{
            'org_id': orgId,
            'full_name': fullName,
            'email': email,
            'phone': phone,
            'role': role.toDb(),
            'branch_ids': branchIds,
            'status': StaffStatus.invited.toDb(),
            'invited_by': invitedBy,
          })
          .select('id')
          .single();
      return row['id'] as String;
    });
  }

  /// The target of a status change: its role, and whether a sign-in is
  /// linked to it. `null` when the row is not there.
  ///
  /// The console reads `id, role, auth_user_id` for the same reason: so a
  /// refusal is a sentence rather than an opaque RLS rejection, and so
  /// reactivating someone who never signed up lands on `invited`.
  Future<StaffStatusTarget?> readStatusTarget(String id) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from(_table)
          .select('id, role, auth_user_id')
          .eq('id', id)
          .maybeSingle();
      if (row == null) return null;
      return (
        role: StaffRole.fromDb(row['role'] as String),
        linked: row['auth_user_id'] != null,
      );
    });
  }

  /// The target's current role, for `updateStaffAssignment`'s read-first
  /// checks. `null` when the row is not there.
  Future<StaffRole?> readRole(String id) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from(_table)
          .select('id, role')
          .eq('id', id)
          .maybeSingle();
      return row == null ? null : StaffRole.fromDb(row['role'] as String);
    });
  }

  /// Sets `status`. Returns how many rows changed.
  ///
  /// `.select('id')` is chained so a row RLS filters out comes back as zero
  /// rather than as a silent success. The console instead adds a redundant
  /// `org_id` filter; this app does not filter by org in Dart (CLAUDE.md).
  Future<int> setStaffStatus(String id, StaffStatus status) {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from(_table)
          .update(<String, dynamic>{'status': status.toDb()})
          .eq('id', id)
          .select('id');
      return rows.length;
    });
  }

  /// Sets `role` and `branch_ids`; an owner's branches are always empty.
  /// Returns how many rows changed -- zero is a refusal RLS filtered out,
  /// never a success.
  Future<int> updateStaffAssignment(
    String id, {
    required StaffRole role,
    required List<String> branchIds,
  }) {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from(_table)
          .update(<String, dynamic>{
            'role': role.toDb(),
            'branch_ids': role == StaffRole.owner ? <String>[] : branchIds,
          })
          .eq('id', id)
          .select('id');
      return rows.length;
    });
  }
}

@riverpod
StaffRepository staffRepository(Ref ref) {
  return StaffRepository(ref.watch(supabaseClientProvider));
}
