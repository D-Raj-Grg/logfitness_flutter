// The staff administration form rules, copied from the console so a mistake
// is a sentence next to the right field rather than a database exception.
//
// Sources, each copied verbatim:
// - `logfitness_saas/lib/validation/staff.ts` (`inviteStaffSchema`,
//   `updateStaffAssignmentSchema`, `resetStaffPasswordSchema`),
// - `logfitness_saas/lib/validation/auth.ts` (`emailSchema`, `passwordSchema`),
// - `logfitness_saas/lib/roles.ts` (`assignableRoles`).
//
// None of this is access control. RLS ("owners and managers invite staff",
// "staff update permitted rows") and the `guard_staff_assignment` /
// `validate_staff_branches` triggers refuse independently; these rules only
// say it first, in the console's words.
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

/// Roles [actorRole] may hand out. Owners appoint anyone; managers staff their
/// own floor but cannot create peers or superiors. Port of the console's
/// `assignableRoles()`; the order is the console's and is the order the role
/// picker shows.
List<StaffRole> assignableRoles(StaffRole actorRole) => switch (actorRole) {
  StaffRole.owner => const <StaffRole>[
    StaffRole.owner,
    StaffRole.manager,
    StaffRole.frontDesk,
    StaffRole.trainer,
  ],
  StaffRole.manager => const <StaffRole>[
    StaffRole.frontDesk,
    StaffRole.trainer,
  ],
  _ => const <StaffRole>[],
};

/// Levels whose roles [actorRole] may edit: strictly below their own. Port
/// of the console's `manageableLevels()`; `public.can_manage_role()`
/// enforces it.
List<StaffRole> manageableLevels(StaffRole? actorRole) => switch (actorRole) {
  StaffRole.owner => const <StaffRole>[
    StaffRole.manager,
    StaffRole.frontDesk,
    StaffRole.trainer,
  ],
  StaffRole.manager => const <StaffRole>[
    StaffRole.frontDesk,
    StaffRole.trainer,
  ],
  _ => const <StaffRole>[],
};

/// The lowest access level (trainer < front desk < manager) that may carry
/// every one of these permissions, given each one's `allowed_roles`; `null`
/// when one is for owners only. Port of the console's `levelFor()`;
/// `public.staff_role_level()` decides.
StaffRole? roleLevelFor(Iterable<List<StaffRole>> allowedRoles) {
  for (final StaffRole level in const <StaffRole>[
    StaffRole.trainer,
    StaffRole.frontDesk,
    StaffRole.manager,
  ]) {
    if (allowedRoles.every((List<StaffRole> a) => a.contains(level))) {
      return level;
    }
  }
  return null;
}

/// The hint above the branch picker (`branchHint` in the invite and edit
/// forms).
String staffBranchHint(StaffRole role) => switch (role) {
  StaffRole.owner => 'Owners see every branch, so there is nothing to assign.',
  StaffRole.manager => 'Pick every branch this manager runs.',
  _ => 'Pick the one branch they work at.',
};

/// Front desk and trainers hold exactly one branch.
bool staffRoleHoldsOneBranch(StaffRole role) =>
    role == StaffRole.frontDesk || role == StaffRole.trainer;

/// The branch picks after [branchId] was ticked or unticked, as the console's
/// `toggleBranch`: for a one-branch role a second choice replaces the first.
List<String> toggleStaffBranch(
  List<String> current,
  String branchId, {
  required bool checked,
  required StaffRole role,
}) {
  if (!checked) {
    return current.where((String id) => id != branchId).toList();
  }
  if (staffRoleHoldsOneBranch(role)) return <String>[branchId];
  return <String>[...current.where((String id) => id != branchId), branchId];
}

/// The branch picks after the role changed, as the console's `changeRole`:
/// owners are org-wide, and a one-branch role keeps only the first pick.
List<String> branchesAfterRoleChange(List<String> current, StaffRole role) {
  if (role == StaffRole.owner) return const <String>[];
  if (role == StaffRole.manager) return current;
  return current.take(1).toList();
}

/// Field keys, the console's form field names.
abstract final class StaffField {
  static const String fullName = 'fullName';
  static const String email = 'email';
  static const String phone = 'phone';

  /// The role picker. `roleId`, as the console's form field.
  static const String role = 'roleId';
  static const String branchIds = 'branchIds';
  static const String password = 'password';
  static const String confirm = 'confirm';
}

/// An invitation that passed [validateInviteStaff], normalised the way the
/// schema's transforms normalise it.
class InviteStaffInput {
  const InviteStaffInput({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.roleId,
    required this.role,
    required this.branchIds,
  });

  final String fullName;

  /// Trimmed and lower-cased.
  final String email;

  /// Trimmed; `null` when blank.
  final String? phone;

  /// The gym role picked (`staff_roles.id`).
  final String roleId;

  /// That role's base role, which the branch rules key on. The controller
  /// reads the role back and refuses a mismatch.
  final StaffRole role;
  final List<String> branchIds;
}

/// Either the cleaned input or the field errors, one sentence per field.
class StaffFormResult<T> {
  const StaffFormResult.valid(T this.value) : fieldErrors = const {};
  const StaffFormResult.invalid(this.fieldErrors) : value = null;

  final T? value;
  final Map<String, String> fieldErrors;

  bool get isValid => value != null;
}

// zod's `.email()` pattern, which is what the console checks against.
final RegExp _email = RegExp(
  r"^(?!\.)(?!.*\.\.)([A-Za-z0-9_'+\-\.]*)[A-Za-z0-9_+-]@([A-Za-z0-9][A-Za-z0-9\-]*\.)+[A-Za-z]{2,}$",
);

/// `emailSchema`: trimmed, required, a valid address, lower-cased. Returns the
/// error sentence, or `null` when valid.
String? staffEmailError(String raw) {
  final String value = raw.trim();
  if (value.isEmpty) return 'Email is required';
  if (!_email.hasMatch(value)) return 'Enter a valid email address';
  return null;
}

/// The two branch-count refinements shared by `inviteStaffSchema` and
/// `updateStaffAssignmentSchema`, mirroring the `validate_staff_branches`
/// trigger. `null` when the count fits [role].
String? staffBranchCountError(StaffRole role, List<String> branchIds) {
  if (role == StaffRole.manager && branchIds.isEmpty) {
    return 'Assign at least one branch';
  }
  if (staffRoleHoldsOneBranch(role) && branchIds.length != 1) {
    return 'Assign exactly one branch';
  }
  return null;
}

/// `inviteStaffSchema`, refinements included. The two branch-count rules
/// mirror the `validate_staff_branches` trigger.
StaffFormResult<InviteStaffInput> validateInviteStaff({
  required String fullName,
  required String email,
  required String phone,
  required String? roleId,
  required StaffRole role,
  required List<String> branchIds,
}) {
  final Map<String, String> errors = <String, String>{};

  final String name = fullName.trim();
  if (name.isEmpty) {
    errors[StaffField.fullName] = 'Name is required';
  } else if (name.length > 120) {
    errors[StaffField.fullName] = 'Name is too long';
  }

  final String? emailError = staffEmailError(email);
  if (emailError != null) errors[StaffField.email] = emailError;

  final String trimmedPhone = phone.trim();
  if (trimmedPhone.length > 32) {
    errors[StaffField.phone] = 'Phone number is too long';
  }

  if (roleId == null || roleId.isEmpty) {
    errors[StaffField.role] = 'Pick a role';
  }

  final String? branchError = staffBranchCountError(role, branchIds);
  if (branchError != null) errors[StaffField.branchIds] = branchError;

  if (errors.isNotEmpty) {
    return StaffFormResult<InviteStaffInput>.invalid(errors);
  }
  return StaffFormResult<InviteStaffInput>.valid(
    InviteStaffInput(
      fullName: name,
      email: email.trim().toLowerCase(),
      phone: trimmedPhone.isEmpty ? null : trimmedPhone,
      roleId: roleId!,
      role: role,
      branchIds: List<String>.unmodifiable(branchIds),
    ),
  );
}

/// `passwordSchema` plus the `confirm` refinement of
/// `resetStaffPasswordSchema`. Length is counted in characters (code points),
/// not trimmed, which is how both zod and the `staff-password-reset` Edge
/// Function count it.
Map<String, String> validateStaffPassword({
  required String password,
  required String confirm,
}) {
  final Map<String, String> errors = <String, String>{};
  final int length = password.runes.length;
  if (length < 8) {
    errors[StaffField.password] = 'Password must be at least 8 characters';
  } else if (length > 72) {
    errors[StaffField.password] = 'Password must be 72 characters or fewer';
  }
  if (password != confirm) {
    errors[StaffField.confirm] = 'Passwords do not match';
  }
  return errors;
}
