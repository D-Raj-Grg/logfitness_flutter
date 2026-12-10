// Mirrors one `public.staff_roles` row: a gym's named role, built-in or
// custom. See `logfitness_saas/supabase/migrations/20261210100000_staff_permissions.sql`.
//
// Every role sits on a `base_role` (the `staff_role` enum), and the database
// keeps `staff.role` equal to the picked role's base role
// (`a_staff_sync_role`), so the base role is still what RLS, the branch rules
// and `assignableRoles()` key on. The name is what people see.
//
// Editing roles and their permissions is the Roles tab (Users & Roles,
// `team_role.dart` / `staff_roles_repository.dart`); here roles are only read
// and picked.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'staff_role.freezed.dart';
part 'staff_role.g.dart';

@freezed
abstract class StaffRoleOption with _$StaffRoleOption {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory StaffRoleOption({
    required String id,
    required String name,
    String? description,
    @Default('slate') String color,
    required StaffRole baseRole,
    @Default(false) bool isSystem,
  }) = _StaffRoleOption;

  factory StaffRoleOption.fromJson(Map<String, dynamic> json) =>
      _$StaffRoleOptionFromJson(json);
}

const Map<StaffRole, int> _rank = <StaffRole, int>{
  StaffRole.owner: 0,
  StaffRole.manager: 1,
  StaffRole.frontDesk: 2,
  StaffRole.trainer: 3,
};

/// The console's order: built-in roles in rank order, then custom roles by
/// name.
List<StaffRoleOption> sortStaffRoles(Iterable<StaffRoleOption> roles) {
  final List<StaffRoleOption> sorted = roles.toList();
  sorted.sort((StaffRoleOption a, StaffRoleOption b) {
    if (a.isSystem != b.isSystem) return a.isSystem ? -1 : 1;
    if (a.isSystem) return _rank[a.baseRole]!.compareTo(_rank[b.baseRole]!);
    return a.name.compareTo(b.name);
  });
  return sorted;
}

/// The role [roleId] names, or -- for a row with no `role_id` -- the built-in
/// role for [baseRole], which is where the database places them
/// (`get_my_permissions()` does the same fallback). `null` when neither is
/// among [roles].
StaffRoleOption? resolveStaffRole(
  List<StaffRoleOption> roles, {
  String? roleId,
  required StaffRole baseRole,
}) {
  for (final StaffRoleOption role in roles) {
    if (roleId != null && role.id == roleId) return role;
  }
  for (final StaffRoleOption role in roles) {
    if (role.isSystem && role.baseRole == baseRole) return role;
  }
  return null;
}
