// Users & Roles: the gym's roles, the permission catalogue, and the writes
// that create, edit and delete a role.
//
// Mirrors the console: the reads are `app/(app)/staff/page.tsx`'s, the writes
// `app/(app)/staff/actions.ts`'s `saveRole` (through `save_staff_role`) and
// `deleteRole` (a read-first delete on `staff_roles`), with the same fallback
// sentences.
//
// The database decides everything: `save_staff_role` checks `roles.manage`
// and that the role is below the caller's own level, keeps a built-in role's
// name and level, works a custom role's access level out from its keys
// (`staff_role_level()`), refuses owner-only keys and -- for a non-owner --
// keys the caller does not hold themselves. RLS lets only `roles.manage`
// delete a custom role below the caller and `guard_staff_role_row` refuses a
// built-in one. Deleting a role moves its holders to the built-in role for
// their level (`on delete set null` + `a_staff_sync_role`). No `org_id`
// filter here is security: RLS scopes every read and write to the caller's
// gym (the console's extra `org_id` filters are not repeated, CLAUDE.md).
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/data/staff/team_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'staff_roles_repository.g.dart';

const String kRoleSaveFallback = 'That role could not be saved.';
const String kRoleDeleteFallback = 'That role could not be deleted.';
const String kRoleNotFound = 'That role could not be found.';
const String kBuiltInRoleDelete = 'Built-in roles cannot be deleted.';
const String kRoleNameTaken = 'A role with that name already exists.';

class StaffRolesRepository {
  const StaffRolesRepository(this._client);

  final SupabaseClient _client;

  /// The permission catalogue, in the console's order.
  Future<List<PermissionDef>> listPermissions() {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from('permissions')
          .select('key, grp, label, sort, allowed_roles')
          .order('sort');
      return rows.map(PermissionDef.fromJson).toList(growable: false);
    });
  }

  /// Every role in the gym with its permissions and head counts, built-in
  /// roles in rank order, then custom roles by name -- the console's
  /// `StaffPage` reads.
  Future<List<TeamRole>> listTeamRoles() {
    return guardFailures(() async {
      final List<dynamic> results =
          await Future.wait<dynamic>(<Future<dynamic>>[
            _client
                .from('staff_roles')
                .select('id, name, description, color, base_role, is_system')
                .order('name'),
            _client
                .from('staff_role_permissions')
                .select('role_id, permission_key'),
            _client.from('staff').select('id, role, role_id, status'),
          ]);
      final PostgrestList roles = results[0] as PostgrestList;
      final PostgrestList rolePerms = results[1] as PostgrestList;
      final PostgrestList staff = results[2] as PostgrestList;

      final Map<String, List<String>> permsByRole = <String, List<String>>{};
      for (final Map<String, dynamic> row in rolePerms) {
        (permsByRole[row['role_id'] as String] ??= <String>[]).add(
          row['permission_key'] as String,
        );
      }

      // Built-in role per base role: where someone with no role_id sits.
      final Map<String, String> systemByBase = <String, String>{
        for (final Map<String, dynamic> role in roles)
          if (role['is_system'] == true)
            role['base_role'] as String: role['id'] as String,
      };

      final Map<String, int> countByRole = <String, int>{};
      final Map<String, int> holdersByRole = <String, int>{};
      for (final Map<String, dynamic> row in staff) {
        final String? roleId = row['role_id'] as String?;
        // Everyone whose row points at the role, whatever their status:
        // deleting the role moves all of them.
        if (roleId != null) {
          holdersByRole[roleId] = (holdersByRole[roleId] ?? 0) + 1;
        }
        final String? effective = roleId ?? systemByBase[row['role']];
        if (row['status'] == 'active' && effective != null) {
          countByRole[effective] = (countByRole[effective] ?? 0) + 1;
        }
      }

      final List<TeamRole> out = <TeamRole>[
        for (final Map<String, dynamic> role in roles)
          TeamRole(
            id: role['id'] as String,
            name: role['name'] as String,
            description: role['description'] as String?,
            color: (role['color'] as String?) ?? 'slate',
            baseRole: StaffRole.fromDb(role['base_role'] as String),
            isSystem: role['is_system'] == true,
            permissions: permsByRole[role['id']] ?? const <String>[],
            userCount: countByRole[role['id']] ?? 0,
            holderCount: holdersByRole[role['id']] ?? 0,
          ),
      ];
      out.sort(compareTeamRoles);
      return out;
    });
  }

  /// `save_staff_role`: create ([id] null) or update a role and replace its
  /// permission set in one call. Returns the role's id. No base role is sent:
  /// the database works the level out from [permissionKeys].
  Future<String> saveStaffRole({
    String? id,
    required String name,
    required String description,
    required String color,
    required List<String> permissionKeys,
  }) async {
    try {
      final Object? data = await _client.rpc<Object?>(
        'save_staff_role',
        params: <String, dynamic>{
          // A real null is how the RPC is told to create, so this map is not
          // passed through `rpcParams`.
          '_id': id,
          '_name': name,
          '_description': description,
          '_color': color,
          '_permission_keys': permissionKeys.toSet().toList(),
        },
      );
      return data is String ? data : (id ?? '');
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        roleWriteFailure(error, kRoleSaveFallback, uniqueName: true),
        stackTrace,
      );
    }
  }

  /// `deleteRole`: a custom role, read first so a built-in one or a missing
  /// one is a sentence rather than an opaque refusal.
  Future<void> deleteStaffRole(String id) async {
    final Map<String, dynamic>? role = await guardFailures(
      () => _client
          .from('staff_roles')
          .select('id, is_system')
          .eq('id', id)
          .maybeSingle(),
    );
    if (role == null) {
      throw const AppFailure(FailureKind.notFound, kRoleNotFound);
    }
    if (role['is_system'] == true) {
      throw const AppFailure(FailureKind.invalid, kBuiltInRoleDelete);
    }
    final PostgrestList deleted;
    try {
      deleted = await _client
          .from('staff_roles')
          .delete()
          .eq('id', id)
          .select('id');
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        roleWriteFailure(error, kRoleDeleteFallback),
        stackTrace,
      );
    }
    if (deleted.isEmpty) {
      throw const AppFailure(FailureKind.refused, kRoleDeleteFallback);
    }
  }
}

/// The console's order: built-in roles in rank order, then custom roles by
/// name.
int compareTeamRoles(TeamRole a, TeamRole b) {
  if (a.isSystem != b.isSystem) return a.isSystem ? -1 : 1;
  if (a.isSystem) {
    return StaffRole.values
        .indexOf(a.baseRole)
        .compareTo(StaffRole.values.indexOf(b.baseRole));
  }
  return a.name.compareTo(b.name);
}

/// The console's `rpcErrorMessage(error, fallback)` for the role writes: the
/// database's own sentence ("Built-in roles keep their name.", "The
/// permission x is not available to a role based on trainer.", "You do not
/// have permission to manage roles."), or [fallback] when it has none.
///
/// Two differences, both toward clearer copy: a duplicate name is the
/// console's "A role with that name already exists." when [uniqueName], and
/// RLS's and the grant system's own Postgres-internal refusals keep the
/// app's generic refusal sentence, as `guardStaffWrite` does.
AppFailure roleWriteFailure(
  Object error,
  String fallback, {
  bool uniqueName = false,
}) {
  final AppFailure mapped = mapError(error);
  if (error is! PostgrestException) return mapped;
  if (uniqueName && error.code == '23505') {
    return AppFailure(
      FailureKind.duplicate,
      kRoleNameTaken,
      cause: error,
      code: error.code,
    );
  }
  final String message = error.message
      .replaceFirst(RegExp(r'^[A-Z0-9]{5}:\s*'), '')
      .trim();
  if (message.contains('row-level security') ||
      message.startsWith('permission denied')) {
    return mapped;
  }
  return AppFailure(
    mapped.kind,
    message.isEmpty ? fallback : message,
    cause: error,
    code: error.code,
  );
}

@riverpod
StaffRolesRepository staffRolesRepository(Ref ref) {
  return StaffRolesRepository(ref.watch(supabaseClientProvider));
}
