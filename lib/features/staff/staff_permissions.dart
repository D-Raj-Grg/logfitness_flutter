// The signed-in staff member's permission keys, held for the session and
// re-read when they could have changed.
//
// WHY THIS EXISTS
//
// Since 2026-12-10 a gym's roles carry permissions (saas
// `feat/staff-permissions`): an owner can make a "Front desk (no refunds)"
// role, and the console hides what that role lacks. This app does the same.
// `staffCapabilitiesProvider` intersects the base-role capability map with
// these keys, so a permission can only ever narrow what the role map offers.
//
// WHEN IT IS READ
//
//   - on sign-in, and whenever the staff identity on the token changes
//     (another person, another gym, another role or branch set) -- the
//     provider rebuilds and reads again;
//   - when the app comes back to the foreground, and when the side menu
//     opens ([refreshStaffPermissions]), so an owner's edit to a role reaches
//     a phone that has been open all day.
//
// WHILE IT IS UNKNOWN
//
// `null` -- before the first read lands, when the read fails, and for a
// session whose token has no staff claims yet (`get_my_permissions()` keys on
// `jwt_staff_id()` and would answer empty) -- means "fall back to the role
// map". The database still refuses whatever the role lacks, so the fallback
// can only over-offer a button, never grant anything. A failed *re*-read
// keeps the last set it had for the same person rather than widening back to
// the role map on a flaky connection.
//
// The state only changes when the set does: the shell's active destination
// resets whenever the capability set is a new object, so a resume that reads
// the same keys must not look like a change.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/staff/permission_key.dart';
import 'package:logfitness_flutter/data/staff/permissions_repository.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';

/// Who the permissions belong to: staff id, gym, base role and branches from
/// the token. `null` when the session has no staff claims (signed out, not
/// linked, or linked with a token that predates the claims).
///
/// A string so a token refresh carrying the same claims compares equal and
/// does not trigger a re-read.
final staffPermissionsIdentityProvider = Provider<String?>((ref) {
  final Principal? principal = ref.watch(principalProvider).value;
  if (principal is! PrincipalStaff) return null;
  final claims = principal.claims;
  final String? staffId = claims.staffId;
  if (staffId == null) return null;
  return <String>[
    staffId,
    claims.orgId,
    claims.staffRole?.name ?? '',
    claims.branchIds.join(','),
  ].join('|');
});

/// The signed-in staff member's permission keys, or `null` while unknown (see
/// the file header for what unknown means).
class StaffPermissions extends Notifier<Set<PermissionKey>?> {
  int _generation = 0;
  String? _identity;

  @override
  Set<PermissionKey>? build() {
    final String? identity = ref.watch(staffPermissionsIdentityProvider);
    _identity = identity;
    _generation++;
    if (identity == null) return null;
    // Read after this build returns: a notifier may not set its own state
    // while it is still building.
    Future<void>.microtask(refresh);
    return null;
  }

  /// Reads the keys again. Safe to call at any time; a call for a session
  /// with no staff identity does nothing, and a response that arrives after
  /// the identity changed is dropped.
  Future<void> refresh() async {
    final String? identity = _identity;
    if (identity == null) return;
    final int generation = ++_generation;
    Set<PermissionKey>? keys;
    try {
      keys = await ref.read(permissionsRepositoryProvider).getMyPermissions();
    } catch (_) {
      // Unknown, not empty: the role map stands in (or the last set read for
      // this same person stays), and the database still refuses.
      keys = null;
    }
    if (!ref.mounted || generation != _generation || identity != _identity) {
      return;
    }
    if (keys == null) return;
    final Set<PermissionKey>? current = state;
    if (current != null && setEquals(current, keys)) return;
    state = Set<PermissionKey>.unmodifiable(keys);
  }
}

final staffPermissionsProvider =
    NotifierProvider<StaffPermissions, Set<PermissionKey>?>(
      StaffPermissions.new,
    );

/// Re-reads the signed-in staff member's permissions. Called on app resume
/// and when the side menu opens.
void refreshStaffPermissions(WidgetRef ref) {
  unawaited(ref.read(staffPermissionsProvider.notifier).refresh());
}
