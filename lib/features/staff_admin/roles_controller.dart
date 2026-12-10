// Users & Roles: the reads behind the Roles tab and the create / edit / delete
// actions, ported from `logfitness_saas/app/(app)/staff/actions.ts`
// (`createRole`, `updateRole`, `deleteRole`) and `lib/validation/staff.ts`
// (`saveRoleSchema`) -- same checks in the same order, same sentences.
//
// The checks here state the rules; `save_staff_role`, RLS and the
// `guard_staff_role_*` triggers enforce them, and their refusals reach the
// screen through [StaffAdminFailed] (`roleWriteFailure`).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/staff/staff_roles_repository.dart';
import 'package:logfitness_flutter/data/staff/team_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/staff/staff_permissions.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';

/// The gym's roles with permissions and head counts, for the Roles tab.
final teamRolesProvider = FutureProvider.autoDispose<List<TeamRole>>((ref) {
  return ref.watch(staffRolesRepositoryProvider).listTeamRoles();
});

/// The permission catalogue, for the role editor.
final permissionCatalogueProvider =
    FutureProvider.autoDispose<List<PermissionDef>>((ref) {
      return ref.watch(staffRolesRepositoryProvider).listPermissions();
    });

/// `saveRoleSchema`'s sentences.
const String kRoleNameRequired = 'Give the role a name';
const String kRoleNameTooLong = 'Keep the name under 60 characters';
const String kRoleDescriptionTooLong =
    'Keep the description under 200 characters';
const String kNewRoleNotOwner = 'A new role cannot be based on Owner.';

/// The first rule [saveRoleSchema] would break, or `null` when the input is
/// fine. [isNew] is `id === null` upstream.
String? validateRoleInput({
  required String name,
  required String description,
  required String color,
  required StaffRole baseRole,
  required bool isNew,
}) {
  final String trimmed = name.trim();
  if (trimmed.isEmpty) return kRoleNameRequired;
  if (trimmed.runes.length > 60) return kRoleNameTooLong;
  if (description.trim().runes.length > 200) {
    return kRoleDescriptionTooLong;
  }
  if (!kRoleColorNames.contains(color)) return kRoleSaveFallback;
  if (isNew && baseRole == StaffRole.owner) return kNewRoleNotOwner;
  return null;
}

class RolesAdmin extends Notifier<bool> {
  @override
  bool build() => false; // true while a write is in flight

  /// `createRole` ([role] null) or `updateRole`.
  Future<StaffAdminOutcome> saveRole({
    TeamRole? role,
    required String name,
    required String description,
    required String color,
    required StaffRole baseRole,
    required List<String> permissionKeys,
  }) async {
    // Stated at the door, as `createRole` does, before the schema.
    if (role == null && baseRole == StaffRole.owner) {
      return const StaffAdminFailed(
        AppFailure(FailureKind.invalid, kNewRoleNotOwner),
      );
    }
    final String? invalid = validateRoleInput(
      name: name,
      description: description,
      color: color,
      baseRole: baseRole,
      isNew: role == null,
    );
    if (invalid != null) {
      return StaffAdminFailed(AppFailure(FailureKind.invalid, invalid));
    }

    state = true;
    try {
      await ref
          .read(staffRolesRepositoryProvider)
          .saveStaffRole(
            id: role?.id,
            name: name.trim(),
            description: description.trim(),
            color: color,
            baseRole: baseRole,
            permissionKeys: permissionKeys,
          );
      _afterWrite();
      final String trimmed = name.trim();
      return StaffAdminSucceeded(
        role != null
            ? '${trimmed.isEmpty ? role.name : trimmed} saved.'
            : '$trimmed created.',
      );
    } on AppFailure catch (failure) {
      return StaffAdminFailed(failure);
    } finally {
      if (ref.mounted) state = false;
    }
  }

  /// `deleteRole`.
  Future<StaffAdminOutcome> deleteRole(TeamRole role) async {
    state = true;
    try {
      await ref.read(staffRolesRepositoryProvider).deleteStaffRole(role.id);
      _afterWrite();
      return StaffAdminSucceeded('${role.name} deleted.');
    } on AppFailure catch (failure) {
      return StaffAdminFailed(failure);
    } finally {
      if (ref.mounted) state = false;
    }
  }

  /// The console's `revalidatePath('/staff')`: the roles, the pickers, the
  /// list's role names -- and the signed-in owner's own permissions, since
  /// editing the Owner role (or the role they hold) changes them.
  void _afterWrite() {
    ref
      ..invalidate(teamRolesProvider)
      ..invalidate(staffRolesProvider)
      ..invalidate(staffListProvider);
    unawaited(ref.read(staffPermissionsProvider.notifier).refresh());
  }
}

final rolesAdminProvider = NotifierProvider<RolesAdmin, bool>(RolesAdmin.new);
