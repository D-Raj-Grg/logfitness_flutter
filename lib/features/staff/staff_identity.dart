// Who is signed in, as the staff shell's chrome names them.
//
// The shell shows the same person in two places -- the app bar's subtitle and
// the side menu's header -- so the display row and the role wording live here
// once instead of being re-derived (and drifting) in each.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/auth/auth_repository.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

/// Fetches the current staff principal's display row, for the one case
/// [Principal.staff] does not already carry it: claims identify a staff
/// principal by id only (`org_id`, `staff_id`, `staff_role`), not by name.
/// [Principal.staffPendingRefresh] already carries a [CurrentStaff] row and
/// does not need this.
///
/// Chrome, not content: callers read `.value` and render without it while the
/// read is in flight or has failed, rather than showing a spinner or an error
/// in the app bar or the menu.
final staffDisplayProvider = FutureProvider.autoDispose<CurrentStaff?>((ref) {
  return ref.watch(authRepositoryProvider).currentStaff();
});

/// Matches the console's `ROLE_LABELS` in `lib/roles.ts`, so the same person
/// reads the same word on both surfaces.
String staffRoleLabel(StaffRole role) => switch (role) {
  StaffRole.owner => 'Owner',
  StaffRole.manager => 'Branch manager',
  StaffRole.frontDesk => 'Front desk',
  StaffRole.trainer => 'Trainer',
};

/// A role's access level, as the console's `LEVEL_LABELS` names it: what a
/// custom role is worked out to be from its ticks.
String staffLevelLabel(StaffRole role) => switch (role) {
  StaffRole.owner => 'Owner',
  StaffRole.manager => 'Manager level',
  StaffRole.frontDesk => 'Front desk level',
  StaffRole.trainer => 'Trainer level',
};
