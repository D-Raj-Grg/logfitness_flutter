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
// `auth_user_id` is never written: an applied migration
// (`20261210060000`) makes it unwritable from clients, and every legitimate writer is a SECURITY DEFINER
// function. It is read once, to tell a linked row from an unlinked one.
//
// `resetStaffPassword` is the one write that is not a table write: the
// console's action uses the service role (`auth.admin`), which no client may
// hold, so it goes through the `staff-password-reset` Edge Function instead.
import 'dart:async';
import 'dart:io';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/data/staff/staff_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'staff_repository.g.dart';

/// What `setStaffStatus` needs to know about the row before writing it.
typedef StaffStatusTarget = ({StaffRole role, bool linked});

/// What the trash actions need to know about the row before writing it.
typedef StaffTrashTarget = ({
  String fullName,
  StaffRole role,
  List<String> branchIds,
  bool trashed,
});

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
            'id, full_name, email, phone, role, role_id, branch_ids, status, '
            'accepted_at, deleted_at',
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
            'id, full_name, email, phone, role, role_id, branch_ids, status, '
            'invited_at, accepted_at, created_at, deleted_at',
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
    required String roleId,
    required List<String> branchIds,
    required String invitedBy,
  }) {
    return guardStaffWrite(() async {
      final Map<String, dynamic> row = await _client
          .from(_table)
          .insert(<String, dynamic>{
            'org_id': orgId,
            'full_name': fullName,
            'email': email,
            'phone': phone,
            // Both, so every trigger sees the derived base role on the same
            // write, as the console does.
            'role_id': roleId,
            'role': role.toDb(),
            'branch_ids': role == StaffRole.owner ? <String>[] : branchIds,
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

  /// The gym's roles, built-in first in rank order, then custom by name.
  /// Every staff role may read them ("staff read their gym's roles").
  Future<List<StaffRoleOption>> listStaffRoles() {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from('staff_roles')
          .select('id, name, description, color, base_role, is_system')
          .order('name');
      return sortStaffRoles(rows.map(StaffRoleOption.fromJson));
    });
  }

  /// One role, read back before it is written onto someone (the console's
  /// `resolvePickedRole`). `null` when it no longer exists.
  Future<StaffRoleOption?> getStaffRole(String roleId) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from('staff_roles')
          .select('id, name, description, color, base_role, is_system')
          .eq('id', roleId)
          .maybeSingle();
      return row == null ? null : StaffRoleOption.fromJson(row);
    });
  }

  /// Sets `status`. Returns how many rows changed.
  ///
  /// `.select('id')` is chained so a row RLS filters out comes back as zero
  /// rather than as a silent success. The console instead adds a redundant
  /// `org_id` filter; this app does not filter by org in Dart (CLAUDE.md).
  Future<int> setStaffStatus(String id, StaffStatus status) {
    return guardStaffWrite(() async {
      final PostgrestList rows = await _client
          .from(_table)
          .update(<String, dynamic>{'status': status.toDb()})
          .eq('id', id)
          .select('id');
      return rows.length;
    });
  }

  /// Sets `role_id` with its base `role`, and `branch_ids`; an owner's
  /// branches are always empty.
  /// Returns how many rows changed -- zero is a refusal RLS filtered out,
  /// never a success.
  Future<int> updateStaffAssignment(
    String id, {
    required String roleId,
    required StaffRole role,
    required List<String> branchIds,
  }) {
    return guardStaffWrite(() async {
      final PostgrestList rows = await _client
          .from(_table)
          .update(<String, dynamic>{
            'role_id': roleId,
            'role': role.toDb(),
            'branch_ids': role == StaffRole.owner ? <String>[] : branchIds,
          })
          .eq('id', id)
          .select('id');
      return rows.length;
    });
  }

  /// What the trash actions need to know before writing: role, branches and
  /// whether the row is already in the trash. `null` when it is not there.
  Future<StaffTrashTarget?> readTrashTarget(String id) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from(_table)
          .select('id, full_name, role, branch_ids, deleted_at')
          .eq('id', id)
          .maybeSingle();
      if (row == null) return null;
      return (
        fullName: row['full_name'] as String,
        role: StaffRole.fromDb(row['role'] as String),
        branchIds: <String>[
          for (final Object? b in (row['branch_ids'] as List<dynamic>? ?? []))
            b as String,
        ],
        trashed: row['deleted_at'] != null,
      );
    });
  }

  /// Moves [id] to the trash (or back out of it with [trashed] false).
  /// `a_staff_trash` forces the person inactive and repeats every reach
  /// check. Returns how many rows changed.
  Future<int> setTrashed(String id, {required bool trashed}) {
    return guardStaffWrite(() async {
      final PostgrestList rows = await _client
          .from(_table)
          .update(<String, dynamic>{
            'deleted_at': trashed
                ? DateTime.now().toUtc().toIso8601String()
                : null,
            if (trashed) 'status': StaffStatus.inactive.toDb(),
          })
          .eq('id', id)
          .select('id');
      return rows.length;
    });
  }

  /// Deletes [id] for good: owners only (RLS) and only from the trash
  /// (`guard_staff_hard_delete`). Anyone with history is still named by it,
  /// and the foreign keys refuse with `23503`. Returns how many rows went.
  Future<int> deleteForever(String id) {
    return guardStaffWrite(() async {
      final PostgrestList rows = await _client
          .from(_table)
          .delete()
          .eq('id', id)
          .select('id');
      return rows.length;
    });
  }

  /// Whether someone in the trash already holds [email], so a re-add can say
  /// "restore them" instead of "already on your team".
  Future<bool> emailIsInTrash(String email) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from(_table)
          .select('id')
          .eq('email', email)
          .not('deleted_at', 'is', null)
          .maybeSingle();
      return row != null;
    });
  }

  /// Sets [staffId]'s password through the `staff-password-reset` Edge
  /// Function, which re-checks everything the console's `resetStaffPassword`
  /// does against the caller's own token. An unlinked row gets an account
  /// (or is linked to the one that already has its email).
  ///
  /// [password] goes in the request body and nowhere else: it is not logged,
  /// not kept, and the response never contains it.
  Future<StaffPasswordReset> resetStaffPassword(
    String staffId,
    String password,
  ) async {
    try {
      final FunctionResponse response = await _client.functions.invoke(
        'staff-password-reset',
        body: <String, dynamic>{'staff_id': staffId, 'password': password},
      );
      return parseStaffPasswordReset(response.data);
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(mapStaffPasswordResetError(error), stackTrace);
    }
  }
}

/// [guardFailures] for a write to `staff` (or a staff-card RPC), keeping the
/// database's own sentence on a refusal.
///
/// `mapError` turns every `42501` into one generic refusal, because RLS's own
/// text ("new row violates row-level security policy") is Postgres-internal.
/// The staff guard triggers raise `insufficient_privilege` with sentences
/// written for a person -- "You do not have permission to add staff.",
/// "You do not have permission to edit staff." -- and those are shown as
/// written, still as a refusal. RLS's and the grant system's own messages keep
/// the generic sentence.
Future<T> guardStaffWrite<T>(Future<T> Function() body) async {
  try {
    return await body();
  } on PostgrestException catch (error, stackTrace) {
    final String message = error.message;
    if (error.code == '42501' &&
        message.isNotEmpty &&
        !message.contains('row-level security') &&
        !message.startsWith('permission denied')) {
      Error.throwWithStackTrace(
        AppFailure(
          FailureKind.refused,
          message,
          cause: error,
          code: error.code,
        ),
        stackTrace,
      );
    }
    Error.throwWithStackTrace(mapError(error, stackTrace), stackTrace);
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(mapError(error, stackTrace), stackTrace);
  }
}

/// How `staff-password-reset` answered a successful call.
enum StaffPasswordResetOutcome {
  /// The linked account's password was set.
  passwordChanged('password_changed'),

  /// No account existed; one was created with this password and linked.
  accountCreated('account_created'),

  /// An account with that email already existed and was not made by this
  /// gym: it was linked and sent a reset email. The typed password was NOT
  /// applied.
  linkedResetEmailSent('linked_reset_email_sent'),

  /// An outcome this build does not know; [StaffPasswordReset.message] is
  /// still the server's sentence.
  unknown('');

  const StaffPasswordResetOutcome(this.wire);

  final String wire;

  static StaffPasswordResetOutcome fromWire(Object? value) =>
      StaffPasswordResetOutcome.values.firstWhere(
        (StaffPasswordResetOutcome o) => o.wire == value && o != unknown,
        orElse: () => StaffPasswordResetOutcome.unknown,
      );
}

/// A successful password reset: what happened, and the console's sentence
/// for it, to show as-is.
class StaffPasswordReset {
  const StaffPasswordReset(this.outcome, this.message);

  final StaffPasswordResetOutcome outcome;
  final String message;
}

/// Shown when the function cannot be reached at all: not deployed yet
/// (404 with no JSON `error`), or no connection.
const String kPasswordResetUnavailable =
    'Password resets are not available yet. Use the web console.';

/// Reads a 2xx body from `staff-password-reset`.
StaffPasswordReset parseStaffPasswordReset(Object? data) {
  final Map<dynamic, dynamic> body = data is Map ? data : const {};
  final Object? message = body['message'];
  return StaffPasswordReset(
    StaffPasswordResetOutcome.fromWire(body['outcome']),
    message is String && message.isNotEmpty
        ? message
        : 'Password changed. They can sign in with it straight away.',
  );
}

/// Turns anything `staff-password-reset` threw into an [AppFailure].
///
/// Since per-gym roles (saas `feat/staff-permissions`) the function also
/// answers 403 `Your role does not allow resetting staff passwords.` when the
/// caller's role lacks `staff.edit`; like every other refusal it is a JSON
/// `error` and is shown as written, as a refusal.
///
/// The function always answers a failure with JSON `{error}` -- a sentence
/// safe to show -- and that sentence is used as written. A response with no
/// `error` did not come from the function: a 404 then means it is not
/// deployed, and a gateway 401 has `{code, message}`; both are keyed on the
/// status, as the function's contract asks. Nothing here can contain the
/// password: the request body is never part of any of these.
AppFailure mapStaffPasswordResetError(Object error) {
  if (error is FunctionException) {
    final Object? details = error.details;
    final Object? sentence = details is Map ? details['error'] : null;
    if (sentence is String && sentence.isNotEmpty) {
      final FailureKind kind = switch (error.status) {
        401 => FailureKind.unauthenticated,
        403 => FailureKind.refused,
        404 => FailureKind.notFound,
        409 => FailureKind.duplicate,
        429 => FailureKind.rateLimited,
        400 || 422 => FailureKind.invalid,
        _ => FailureKind.unknown,
      };
      return AppFailure(kind, sentence, code: 'http_${error.status}');
    }
    return switch (error.status) {
      429 => mapError(error),
      0 ||
      404 => const AppFailure(FailureKind.unknown, kPasswordResetUnavailable),
      401 => const AppFailure(
        FailureKind.unauthenticated,
        'Your session has expired. Sign in again to continue.',
      ),
      _ => AppFailure(
        FailureKind.unknown,
        'Something went wrong',
        code: 'http_${error.status}',
      ),
    };
  }
  if (error is SocketException ||
      error is HttpException ||
      error is TimeoutException ||
      error.runtimeType.toString() == 'ClientException') {
    return const AppFailure(FailureKind.offline, kPasswordResetUnavailable);
  }
  return mapError(error);
}

@riverpod
StaffRepository staffRepository(Ref ref) {
  return StaffRepository(ref.watch(supabaseClientProvider));
}
