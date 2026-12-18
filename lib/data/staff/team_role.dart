// What the Users & Roles editor needs: the permission catalogue and each of the
// gym's roles with its permission set and head counts.
//
// Mirrors the console's `PermissionDef` and `TeamRole`
// (`logfitness_saas/components/staff/role-types.ts`) and the rows its
// `app/(app)/staff/page.tsx` reads: `permissions`, `staff_roles`,
// `staff_role_permissions`, and `staff (id, role_id, status)` for the counts.
// The pickers keep using the lighter `StaffRoleOption` (`staff_role.dart`).
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'team_role.freezed.dart';
part 'team_role.g.dart';

/// One row of `public.permissions`.
@freezed
abstract class PermissionDef with _$PermissionDef {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PermissionDef({
    required String key,
    required String grp,
    required String label,
    @Default(0) int sort,

    /// The access levels allowed to carry this key.
    required List<StaffRole> allowedRoles,
  }) = _PermissionDef;

  factory PermissionDef.fromJson(Map<String, dynamic> json) =>
      _$PermissionDefFromJson(json);
}

/// A role (built-in or custom) as the Users & Roles screen shows it.
@freezed
abstract class TeamRole with _$TeamRole {
  const factory TeamRole({
    required String id,
    required String name,
    String? description,
    @Default('slate') String color,

    /// The access level: fixed for a built-in role, worked out from the keys
    /// for a custom one (`staff_roles.base_role`).
    required StaffRole baseRole,
    @Default(false) bool isSystem,

    /// The role's permission keys, as stored (`staff_role_permissions`).
    @Default(<String>[]) List<String> permissions,

    /// Active staff on this role.
    @Default(0) int userCount,

    /// Everyone holding this `role_id`, whatever their status: what a delete
    /// moves.
    @Default(0) int holderCount,
  }) = _TeamRole;
}

/// The colours a role can wear, in the console's order (`ROLE_COLOR_NAMES`).
/// The database stores only the name.
const List<String> kRoleColorNames = <String>[
  'red',
  'orange',
  'amber',
  'green',
  'teal',
  'blue',
  'violet',
  'pink',
  'slate',
];
