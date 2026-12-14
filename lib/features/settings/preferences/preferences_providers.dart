// Reads and the write behind Settings -> Preferences. Hand-written, matching
// the letterhead providers.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/orgs/org_settings_repository.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/validation/org_preferences.dart';
import 'package:logfitness_flutter/features/members/member_detail_controller.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

final FutureProvider<OrgPreferences?> orgPreferencesProvider =
    FutureProvider<OrgPreferences?>((Ref ref) async {
      final String? orgId = ref.watch(claimsProvider)?.orgId;
      if (orgId == null) return null;
      return ref.watch(orgSettingsRepositoryProvider).preferences(orgId);
    });

/// Null on success, the failure otherwise. `true` state while saving.
class PreferencesSaveController extends Notifier<bool> {
  @override
  bool build() => false;

  Future<AppFailure?> save(OrgPreferences values) async {
    state = true;
    try {
      await ref.read(orgSettingsRepositoryProvider).savePreferences(values);
      _refresh();
      return null;
    } catch (error, stackTrace) {
      // A half-applied save is possible (several keys); re-read either way.
      _refresh();
      return mapError(error, stackTrace);
    } finally {
      // The attendance surfaces cache this switch; whether the save landed or
      // only half did, they must read it again rather than keep a stale answer.
      ref.invalidate(trackCheckOutProvider);
      state = false;
    }
  }

  /// Everything that read these settings. The freeze switch is also read by
  /// the member profile -- as the switch itself, and folded into the overview's
  /// `freeze_available` -- and both are cached, so without this a desk that has
  /// just turned freezing off would keep seeing a live Freeze tile.
  void _refresh() {
    ref.invalidate(orgPreferencesProvider);
    ref.invalidate(freezeEnabledProvider);
    ref.invalidate(memberProfileProvider);
  }
}

final NotifierProvider<PreferencesSaveController, bool>
preferencesSaveProvider = NotifierProvider<PreferencesSaveController, bool>(
  PreferencesSaveController.new,
);
