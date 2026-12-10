// The gym's closed days, mirroring the web console's
// `logfitness_saas/lib/db/org-schedule.ts`.
//
// Two stores, both org-level: the weekly-off weekdays live in
// `orgs.settings.weekly_off` and are written through `set_org_setting` (never
// `orgs.update`, which would replace the whole bag); one-off holidays are rows
// of `org_holidays`, written only through `add_org_holiday` and
// `remove_org_holiday` (insert, update and delete are revoked from clients).
//
// Owner and manager may write all three; the database refuses anyone else with
// `42501`, which has to reach the screen. Staff of any role can read.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/orgs/org_schedule.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// The arguments of `add_org_holiday(p_on_date date, p_name text)`.
///
/// The date goes as a plain `yyyy-MM-dd` (a full timestamp would drift a day
/// across the org's offset). `plainDate` takes the calendar day the value
/// shows, so a local-midnight date from a picker is not converted to UTC first,
/// which east of Greenwich is the day before. The name is trimmed as the RPC
/// does.
Map<String, dynamic> addOrgHolidayParams(DateTime onDate, String name) =>
    <String, dynamic>{
      'p_on_date': plainDateToWire(plainDate(onDate)),
      'p_name': name.trim(),
    };

/// The arguments of `remove_org_holiday(p_id uuid)`.
Map<String, dynamic> removeOrgHolidayParams(String id) => <String, dynamic>{
  'p_id': id,
};

/// The arguments of `set_org_setting` for the weekly days off: ISO weekdays,
/// sorted and deduplicated (the console sorts before it sends; the database
/// stores them the same way).
Map<String, dynamic> weeklyOffSettingParams(List<int> days) =>
    <String, dynamic>{
      '_key': 'weekly_off',
      '_value': (days.toSet().toList()..sort()),
    };

/// RLS scopes every query below to the caller's org. Nothing here filters by
/// `org_id` as security.
class OrgScheduleRepository {
  const OrgScheduleRepository(this._client);

  final SupabaseClient _client;

  /// The weekdays the gym is closed, read off the org's own settings, or null
  /// when RLS hides the org row. Mirrors `getOrgProfile` + `readWeeklyOff`.
  Future<List<int>?> weeklyOff(String orgId) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from('orgs')
          .select('settings')
          .eq('id', orgId)
          .maybeSingle();
      return row == null ? null : readWeeklyOff(row['settings']);
    });
  }

  /// Every holiday, soonest first. Mirrors `listOrgHolidays`.
  Future<List<OrgHoliday>> listOrgHolidays() {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from('org_holidays')
          .select('id, on_date, name')
          // Explicit: postgrest-dart's `order` defaults to descending.
          .order('on_date', ascending: true);
      return rows.map(OrgHoliday.fromJson).toList(growable: false);
    });
  }

  Future<void> addOrgHoliday(DateTime onDate, String name) {
    return guardFailures(() async {
      await _client.rpc<dynamic>(
        'add_org_holiday',
        params: addOrgHolidayParams(onDate, name),
      );
    });
  }

  Future<void> removeOrgHoliday(String id) {
    return guardFailures(() async {
      await _client.rpc<dynamic>(
        'remove_org_holiday',
        params: removeOrgHolidayParams(id),
      );
    });
  }

  /// `set_org_setting` lets a manager write this one key; every other key is
  /// owner-only.
  Future<void> setWeeklyOff(List<int> days) {
    return guardFailures(() async {
      await _client.rpc<dynamic>(
        'set_org_setting',
        params: weeklyOffSettingParams(days),
      );
    });
  }
}

final Provider<OrgScheduleRepository> orgScheduleRepositoryProvider =
    Provider<OrgScheduleRepository>(
      (Ref ref) => OrgScheduleRepository(ref.watch(supabaseClientProvider)),
    );
