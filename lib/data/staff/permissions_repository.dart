// The signed-in staff member's permission keys. Mirrors the console's
// `getMyPermissions` (`logfitness_saas/lib/permissions.ts`): one call to
// `get_my_permissions()`, unknown keys dropped.
//
// The database resolves the set -- the person's role (`staff.role_id`, or the
// built-in role for their base role), capped by each key's `allowed_roles`,
// with an owner always keeping `staff.view`, `staff.edit` and `roles.manage`.
// It is read live from the tables, so an owner's edit to a role applies on the
// next read; no token refresh is needed.
//
// What the app does with it is UX only (`staff_capabilities.dart`): RLS, the
// guard triggers and `has_permission()` inside the RPCs refuse independently.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/data/staff/permission_key.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'permissions_repository.g.dart';

class PermissionsRepository {
  const PermissionsRepository(this._client);

  final SupabaseClient _client;

  /// `getMyPermissions`: the caller's keys. Empty for anyone without an
  /// active staff row in the token's gym.
  Future<Set<PermissionKey>> getMyPermissions() {
    return guardFailures(() async {
      final Object? data = await _client.rpc<Object?>('get_my_permissions');
      if (data is! List) return const <PermissionKey>{};
      return PermissionKey.parseAll(data);
    });
  }
}

@riverpod
PermissionsRepository permissionsRepository(Ref ref) {
  return PermissionsRepository(ref.watch(supabaseClientProvider));
}
