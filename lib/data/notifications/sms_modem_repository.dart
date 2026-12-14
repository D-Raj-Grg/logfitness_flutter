// The SIM modems the gym has set up: what each last reported, the owner's
// settings for them and for the SMS route, and the commands sent to them.
//
// Mirrors `logfitness_saas/lib/db/sms-modem.ts` as far as Settings >
// Notifications > Sending needs it, plus the three `set_org_setting` keys that
// page writes. Flagging a device as a SIM modem rekeys it and belongs to the
// Devices screen; call forwarding stays on the console.
//
// Both modem tables are readable by any staff of the org, so the delivery log
// can name a reader for a manager too. Every write here is an RPC the database
// keeps to the owner. Nothing filters by `org_id` on the modem tables: RLS is
// the boundary.
//
// A repository is the only thing that touches `supabase` (PLANNING.md §6).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/data/phone/phone_failure.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// `orgs.settings.sms_retry_max` and `sms_give_up_hours`, with the gym's
/// timezone for "sent today" and "last seen".
class SmsSendingSettings {
  const SmsSendingSettings({
    this.retryMax = kSmsRetryDefault,
    this.giveUpHours = kSmsGiveUpDefault,
    this.timezone = kDefaultTimezone,
  });

  /// Anything absent, fractional or out of bounds reads as the default, as the
  /// console's `intSetting` has it.
  factory SmsSendingSettings.fromRow(Map<String, dynamic>? row) {
    final Object? bag = row?['settings'];
    int read(String key, int min, int max, int fallback) {
      final Object? value = bag is Map ? bag[key] : null;
      if (value is! num || value != value.roundToDouble()) return fallback;
      return value >= min && value <= max ? value.toInt() : fallback;
    }

    final Object? timezone = row?['timezone'];
    return SmsSendingSettings(
      retryMax: read('sms_retry_max', 1, kSmsRetryMax, kSmsRetryDefault),
      giveUpHours: read(
        'sms_give_up_hours',
        1,
        kSmsGiveUpMax,
        kSmsGiveUpDefault,
      ),
      timezone: timezone is String ? timezone : kDefaultTimezone,
    );
  }

  final int retryMax;
  final int giveUpHours;
  final String timezone;
}

const int kSmsRetryDefault = 4;
const int kSmsRetryMax = 10;
const int kSmsGiveUpDefault = 24;
const int kSmsGiveUpMax = 72;

/// The four commands this app queues.
enum DeviceCommandKind {
  checkBalance('check_balance', 'Check balance'),
  testSms('test_sms', 'Test SMS'),
  restartSim('restart_sim', 'Restart SIM'),
  restartDevice('restart_device', 'Restart device');

  const DeviceCommandKind(this.wire, this.label);

  final String wire;
  final String label;
}

enum DeviceCommandStatus {
  queued('Waiting for the device'),
  picked('Device is on it'),
  done('Done'),
  failed('Failed'),
  expired('Expired');

  const DeviceCommandStatus(this.label);

  final String label;

  bool get finished => this == done || this == failed || this == expired;
}

/// A queued command is only marked expired lazily by the database, so the
/// rule is applied on read too.
const Duration kDeviceCommandExpiry = Duration(minutes: 10);

/// One `device_commands` row.
class DeviceCommand {
  const DeviceCommand({
    required this.id,
    required this.kind,
    required this.status,
    this.result,
    this.createdAt,
  });

  /// [now] ages a queued row by its `created_at`, which compares this phone's
  /// clock with the server's: only for a row loaded cold. A command this app
  /// queued is aged with [aged] instead.
  factory DeviceCommand.fromRow(
    Map<String, dynamic> row, {
    required DeviceCommandKind kind,
    DateTime? now,
  }) {
    final DateTime? created = DateTime.tryParse(
      (row['created_at'] as String?) ?? '',
    );
    DeviceCommandStatus status =
        DeviceCommandStatus.values.asNameMap()[row['status']] ??
        DeviceCommandStatus.queued;
    if (status == DeviceCommandStatus.queued &&
        now != null &&
        created != null &&
        now.difference(created) > kDeviceCommandExpiry) {
      status = DeviceCommandStatus.expired;
    }
    return DeviceCommand(
      id: row['id'] as String,
      kind: kind,
      status: status,
      result: row['result'] as String?,
      createdAt: created,
    );
  }

  static const String columns =
      'id, command, status, result, created_at, picked_at, done_at';

  final String id;
  final DeviceCommandKind kind;
  final DeviceCommandStatus status;
  final String? result;
  final DateTime? createdAt;

  /// This command [age] after this app queued it. The server gives it ten
  /// minutes to be picked up and ten more to report, and only marks it expired
  /// when the device next checks in.
  DeviceCommand aged(Duration age) {
    final String? reason = switch (status) {
      DeviceCommandStatus.queued when age > kDeviceCommandExpiry =>
        'The device did not pick this up within 10 minutes',
      DeviceCommandStatus.picked when age > kDeviceCommandExpiry * 2 =>
        'The device did not report a result within 10 minutes',
      _ => null,
    };
    if (reason == null) return this;
    return DeviceCommand(
      id: id,
      kind: kind,
      status: DeviceCommandStatus.expired,
      result: result ?? reason,
      createdAt: createdAt,
    );
  }
}

/// Whether a write could have happened despite [failure]. A database answer
/// means it did not; a lost connection, a gateway's 5xx or an unreadable reply
/// says nothing either way.
bool smsWriteMayHaveRun(AppFailure failure) {
  if (failure.kind == FailureKind.offline) return true;
  if (failure.cause is PostgrestException) {
    return RegExp(r'^5\d\d$').hasMatch(failure.code ?? '');
  }
  return failure.kind == FailureKind.unknown;
}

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

  /// The retry policy and timezone of [orgId].
  Future<SmsSendingSettings> sendingSettings(String orgId) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from('orgs')
          .select('settings, timezone')
          .eq('id', orgId)
          .maybeSingle();
      return SmsSendingSettings.fromRow(row);
    });
  }

  Future<void> setSmsRoute(SmsRoute route) =>
      _setOrgSetting('sms_route', route.name);

  Future<void> setSmsRetryMax(int tries) =>
      _setOrgSetting('sms_retry_max', tries);

  Future<void> setSmsGiveUpHours(int hours) =>
      _setOrgSetting('sms_give_up_hours', hours);

  /// Owner only, one atomic merge of one key.
  Future<void> _setOrgSetting(String key, Object value) {
    return guardPhoneRpc(() async {
      await _client.rpc<Object?>(
        'set_org_setting',
        params: <String, dynamic>{'_key': key, '_value': value},
      );
    });
  }

  /// Only what is given is written: the RPC keeps the stored value for an
  /// omitted argument, and an empty [balanceUssd] clears the code. The two
  /// fallback arguments the function still declares are never sent.
  Future<void> updateSmsModemSettings(
    String deviceId, {
    bool? enabled,
    int? dailyLimit,
    String? balanceUssd,
    int? sendGapSec,
    int? networkPauseMin,
  }) {
    return guardPhoneRpc(() async {
      await _client.rpc<Object?>(
        'update_sms_modem_settings',
        params: rpcParams(<String, dynamic>{
          'p_device_id': deviceId,
          'p_enabled': enabled,
          'p_daily_limit': dailyLimit,
          'p_balance_ussd': balanceUssd,
          'p_send_gap_sec': sendGapSec,
          'p_network_pause_min': networkPauseMin,
        }),
      );
    });
  }

  /// Queues a command; the device pulls it on its next heartbeat. [to] and
  /// [body] are for [DeviceCommandKind.testSms] only.
  Future<DeviceCommand> queueDeviceCommand(
    String deviceId,
    DeviceCommandKind kind, {
    String? to,
    String? body,
  }) {
    return guardPhoneRpc(() async {
      final Map<String, dynamic> row = await _client.rpc<Map<String, dynamic>>(
        'queue_device_command',
        params: <String, dynamic>{
          'p_device_id': deviceId,
          'p_command': kind.wire,
          'p_args': <String, dynamic>{
            if (kind == DeviceCommandKind.testSms) ...<String, dynamic>{
              'to': (to ?? '').replaceAll(RegExp(r'[\s-]'), ''),
              'body': (body ?? '').trim(),
            },
          },
        },
      );
      return DeviceCommand.fromRow(row, kind: kind);
    });
  }

  /// One command's progress, or null when the row cannot be seen.
  Future<DeviceCommand?> readDeviceCommand(
    String commandId,
    DeviceCommandKind kind,
  ) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from('device_commands')
          .select(DeviceCommand.columns)
          .eq('id', commandId)
          .maybeSingle();
      return row == null ? null : DeviceCommand.fromRow(row, kind: kind);
    });
  }

  /// The newest test SMS the server still holds for [deviceId], if any. For a
  /// screen opened, or a reply lost, while one may yet go out.
  Future<DeviceCommand?> readPendingTestSms(String deviceId) {
    return guardFailures(() async {
      final Map<String, dynamic>? row = await _client
          .from('device_commands')
          .select(DeviceCommand.columns)
          .eq('device_id', deviceId)
          .eq('command', DeviceCommandKind.testSms.wire)
          .inFilter('status', <String>[
            DeviceCommandStatus.queued.name,
            DeviceCommandStatus.picked.name,
          ])
          // The server expires lazily, so an offline device keeps old rows.
          // An hour is far past that, and forgiving of a wrong phone clock.
          .gte(
            'created_at',
            DateTime.now()
                .toUtc()
                .subtract(const Duration(hours: 1))
                .toIso8601String(),
          )
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      return row == null
          ? null
          : DeviceCommand.fromRow(row, kind: DeviceCommandKind.testSms);
    });
  }
}

final Provider<SmsModemRepository> smsModemRepositoryProvider =
    Provider<SmsModemRepository>(
      (Ref ref) => SmsModemRepository(ref.watch(supabaseClientProvider)),
    );
