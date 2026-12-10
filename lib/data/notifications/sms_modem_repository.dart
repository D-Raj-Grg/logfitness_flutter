// The SIM modems the gym has set up, and what each last reported.
//
// Mirrors `listSmsModemDevices` in `logfitness_saas/lib/db/sms-modem.ts` -- and
// only that one export. Switching a device on, its pacing and call forwarding
// and the commands sent to it are the console's SIM Phone page, which is not in
// this app; what the delivery log needs is read-only: which readers carry a SIM
// (so a "SIM" row can name the one it went out on) and whether any is online
// (so the route banner can say the SIM is away).
//
// Both tables are readable by any staff of the org ("staff read devices in
// their org", "staff read sms modems in their org"), so a manager sees the same
// list an owner does. Nothing here filters by `org_id`: RLS is the boundary.
//
// A repository is the only thing that touches `supabase` (PLANNING.md §6).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

class SmsModemRepository {
  const SmsModemRepository(this._client);

  final SupabaseClient _client;

  /// Every device with `sms_modem` on, and its live status. The `sms_modems`
  /// row is absent until the first heartbeat, so [SmsModemDevice.modem] is
  /// null for a device that has never reported.
  Future<List<SmsModemDevice>> listSmsModemDevices() async {
    return guardFailures(() async {
      final List<List<Map<String, dynamic>>> results =
          await Future.wait<List<Map<String, dynamic>>>(
            <Future<List<Map<String, dynamic>>>>[
              _client
                  .from('devices')
                  .select(SmsModemDevice.columns)
                  .eq('sms_modem', true)
                  // postgrest-dart's `order` defaults to descending, unlike
                  // the console's `.order('name')`.
                  .order('name', ascending: true),
              _client.from('sms_modems').select(SmsModemStatus.columns),
            ],
          );

      final Map<String, SmsModemStatus> byDevice = <String, SmsModemStatus>{
        for (final Map<String, dynamic> row in results[1])
          row['device_id'] as String: SmsModemStatus.fromRow(row),
      };

      return results[0]
          .map(
            (Map<String, dynamic> row) =>
                SmsModemDevice.fromRow(row, modem: byDevice[row['id']]),
          )
          .toList(growable: false);
    });
  }
}

final Provider<SmsModemRepository> smsModemRepositoryProvider =
    Provider<SmsModemRepository>(
      (Ref ref) => SmsModemRepository(ref.watch(supabaseClientProvider)),
    );
