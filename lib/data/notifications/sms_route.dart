// Which road SMS takes for this gym, and whether anything is on it.
//
// Dart twin of three things in the console: the `SmsSendingStatus` type and the
// rule inside `getSmsSendingStatus` (`lib/db/notifications.ts`), the
// `SmsModemDevice` / `SmsModemStatus` shapes (`lib/db/sms-modem.ts`) and the
// status helpers in `lib/notifications/sms-modem.ts`. Two readers: the delivery
// log's route banner and Settings > Notifications > Sending.
//
// ONE ROUTE PER GYM, NO FALLBACK (migration `20261210010000_sms_single_route`).
// `orgs.settings.sms_route` is `sim` or `gateway`; a SIM-route SMS waits for the
// SIM however long it is off, and a gateway-route one never touches the SIM.
// That is why the delivery log needs a banner at all: "nothing is going out"
// has exactly two causes now, one per route, and each has its own sentence.
//
// Everything here is pure -- the RPCs and the table reads live in
// `notifications_repository.dart` and `sms_modem_repository.dart` -- so the
// decision table can be tested without a client.
//
// NOT MIRRORED, ON PURPOSE: the console falls back to the `orgs.settings` bag
// when the `sms_route` RPC cannot be called. `sms_route()` itself reads that
// bag, so the fallback only helps when the RPC alone is unreachable, and
// carrying the whole settings jsonb into this app for that is more than a
// banner that must never take a screen down is worth. The next fallback (which
// the console also has) still applies: the SIM route if a modem is set up,
// otherwise the gateway.
import 'package:flutter/foundation.dart';

import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

/// `orgs.settings.sms_route`.
enum SmsRoute {
  sim,
  gateway;

  /// The wire value, or null for anything that is not one of the two. The RPC
  /// answers null for a caller from another org, and an unknown third route is
  /// not something to guess at.
  static SmsRoute? fromWire(Object? value) => switch (value) {
    'sim' => SmsRoute.sim,
    'gateway' => SmsRoute.gateway,
    _ => null,
  };
}

/// An `sms_modems` row, less the call-forwarding and delivery-report columns,
/// which belong to the console's Phone page.
@immutable
class SmsModemStatus {
  const SmsModemStatus({
    required this.deviceId,
    required this.enabled,
    required this.paused,
    this.lastSeenAt,
    this.simState,
    this.regState,
    this.dailyLimit = kSmsDailyLimitDefault,
    this.balanceUssd,
    this.fw,
    this.csq,
    this.operatorName,
    this.balanceText,
    this.balanceAt,
    this.sentToday = 0,
    this.sentDay,
    this.lastError,
    this.updatedAt,
    this.sendGapSec = kSmsSendGapDefault,
    this.networkPauseMin = kSmsNetworkPauseDefault,
  });

  factory SmsModemStatus.fromRow(Map<String, dynamic> row) {
    DateTime? instant(String key) {
      final Object? value = row[key];
      return value is String ? DateTime.tryParse(value) : null;
    }

    int number(String key, int fallback) =>
        (row[key] as num?)?.toInt() ?? fallback;

    return SmsModemStatus(
      deviceId: row['device_id'] as String,
      enabled: row['enabled'] == true,
      paused: row['paused'] == true,
      lastSeenAt: instant('last_seen_at'),
      simState: row['sim_state'] as String?,
      regState: row['reg_state'] as String?,
      dailyLimit: number('daily_limit', kSmsDailyLimitDefault),
      balanceUssd: row['balance_ussd'] as String?,
      fw: row['fw'] as String?,
      csq: (row['csq'] as num?)?.toInt(),
      operatorName: row['operator'] as String?,
      balanceText: row['balance_text'] as String?,
      balanceAt: instant('balance_at'),
      sentToday: number('sent_today', 0),
      sentDay: row['sent_day'] as String?,
      lastError: row['last_error'] as String?,
      updatedAt: instant('updated_at'),
      sendGapSec: number('send_gap_sec', kSmsSendGapDefault),
      networkPauseMin: number('network_pause_min', kSmsNetworkPauseDefault),
    );
  }

  /// Columns read from `sms_modems`.
  static const String columns =
      'device_id, enabled, paused, daily_limit, balance_ussd, last_seen_at, '
      'fw, csq, operator, sim_state, reg_state, balance_text, balance_at, '
      'sent_today, sent_day, last_error, updated_at, send_gap_sec, '
      'network_pause_min';

  final String deviceId;
  final bool enabled;
  final bool paused;
  final DateTime? lastSeenAt;
  final String? simState;
  final String? regState;
  final int dailyLimit;
  final String? balanceUssd;
  final String? fw;

  /// 0..31, 99 for unknown.
  final int? csq;
  final String? operatorName;
  final String? balanceText;
  final DateTime? balanceAt;
  final int sentToday;

  /// The gym's calendar day [sentToday] counts, `YYYY-MM-DD`.
  final String? sentDay;
  final String? lastError;
  final DateTime? updatedAt;
  final int sendGapSec;
  final int networkPauseMin;
}

/// The column defaults, shown for a modem that has never reported.
const int kSmsDailyLimitDefault = 300;
const int kSmsSendGapDefault = 30;
const int kSmsNetworkPauseDefault = 30;

/// A device flagged as carrying a SIM, with its modem row once it has reported.
@immutable
class SmsModemDevice {
  const SmsModemDevice({
    required this.id,
    required this.name,
    required this.branchId,
    required this.status,
    this.lastSeenAt,
    this.modem,
  });

  factory SmsModemDevice.fromRow(
    Map<String, dynamic> row, {
    SmsModemStatus? modem,
  }) {
    return SmsModemDevice(
      id: row['id'] as String,
      name: (row['name'] as String?) ?? '',
      branchId: row['branch_id'] as String,
      status: (row['status'] as String?) ?? '',
      lastSeenAt: DateTime.tryParse((row['last_seen_at'] as String?) ?? ''),
      modem: modem,
    );
  }

  /// Columns read from `devices`.
  static const String columns = 'id, name, branch_id, status, last_seen_at';

  final String id;
  final String name;
  final String branchId;

  /// `active` or `disabled` (`device_status`). Text here, as the console has
  /// it: the only thing asked of it is "is it active".
  final String status;

  /// The board's own last check-in (door traffic), not the modem's heartbeat.
  final DateTime? lastSeenAt;

  /// Null until the first heartbeat -- the `sms_modems` row does not exist
  /// before the device has reported once.
  final SmsModemStatus? modem;

  bool get isActive => status == 'active';

  /// Enabled on an active device: what "a SIM is set up" means to the banner.
  bool get isConfigured => isActive && (modem?.enabled ?? false);
}

/// The heartbeat is every 60 s; three missed ones is offline.
const Duration kSmsModemOnlineWindow = Duration(minutes: 3);

/// The contract's online rule, verbatim from `smsModemOnline`: enabled, not
/// paused, seen in the last three minutes, SIM ready and registered at home or
/// roaming. [now] is passed in so two callers agree on the same instant.
bool smsModemOnline(SmsModemStatus? modem, DateTime now) {
  if (modem == null) return false;
  if (!modem.enabled || modem.paused) return false;
  final DateTime? seen = modem.lastSeenAt;
  if (seen == null) return false;
  if (now.difference(seen) > kSmsModemOnlineWindow) return false;
  if (modem.simState != 'READY') return false;
  return modem.regState == 'home' || modem.regState == 'roaming';
}

/// Why a modem is not online, in one short phrase; null when it is. The order
/// is the console's (`smsModemOfflineReason`).
String? smsModemOfflineReason(SmsModemStatus? modem, DateTime now) {
  if (modem == null) return 'Never reported in';
  if (!modem.enabled) return 'Turned off here';
  if (modem.paused) return 'Paused on the device';
  final DateTime? seen = modem.lastSeenAt;
  if (seen == null) return 'Never reported in';
  if (now.difference(seen) > kSmsModemOnlineWindow) {
    return 'Not heard from in over 3 minutes';
  }
  if (modem.simState != 'READY') return 'SIM: ${modem.simState ?? 'unknown'}';
  if (modem.regState != 'home' && modem.regState != 'roaming') {
    return 'Network: ${modem.regState ?? 'unknown'}';
  }
  return null;
}

/// Online as a card shows it: the modem's rule, on an active device.
bool smsDeviceOnline(SmsModemDevice device, DateTime now) =>
    device.isActive && smsModemOnline(device.modem, now);

/// [smsModemOfflineReason], with the disabled device first.
String? smsDeviceOfflineReason(SmsModemDevice device, DateTime now) =>
    device.status == 'disabled'
    ? 'Device is disabled'
    : smsModemOfflineReason(device.modem, now);

/// CSQ 0..31 to 0..4 bars. 99 is "unknown" and draws none.
int smsSignalBars(int? csq) {
  if (csq == null || csq == 99 || csq < 0) return 0;
  if (csq >= 20) return 4;
  if (csq >= 15) return 3;
  if (csq >= 10) return 2;
  if (csq >= 2) return 1;
  return 0;
}

/// dBm = -113 + 2 x csq, null when the modem does not know.
int? smsSignalDbm(int? csq) =>
    csq == null || csq == 99 || csq < 0 ? null : -113 + 2 * csq;

/// Parts sent on the gym's current day [today] (`YYYY-MM-DD`). The counter is
/// only rolled over by the next heartbeat, so yesterday's reads as 0.
int smsSentTodayFor(SmsModemStatus modem, String today) =>
    modem.sentDay == today ? modem.sentToday : 0;

/// Whether any active device has a modem that is online right now.
bool anySimOnline(List<SmsModemDevice> devices, DateTime now) => devices.any(
  (SmsModemDevice device) =>
      device.isActive && smsModemOnline(device.modem, now),
);

/// The gateway SMS goes out through on the gateway route: the active `sms` row.
NotificationProvider? activeSmsGateway(List<NotificationProvider> providers) {
  for (final NotificationProvider provider in providers) {
    if (provider.channel == NotificationChannel.sms && provider.isActive) {
      return provider;
    }
  }
  return null;
}

/// Which route SMS takes and whether it can send at all.
@immutable
class SmsSendingStatus {
  const SmsSendingStatus({
    required this.route,
    required this.canSend,
    required this.simConfigured,
    required this.simOffline,
    this.simOfflineSince,
    this.routeGuessed = false,
  });

  /// The effective route: the owner's setting, or the database's default.
  final SmsRoute route;

  /// `sms_route` could not be read and [route] is worked out from the rows.
  /// Good enough for a hint, not to be shown or acted on as the setting.
  final bool routeGuessed;

  /// Whether an SMS queued now has something to go out on.
  final bool canSend;

  /// The SIM route: is a modem enabled on an active device?
  final bool simConfigured;

  /// The SIM route: a modem is set up but none is online (including never
  /// seen).
  final bool simOffline;

  /// The SIM route: when the modem was last heard from, if none is online.
  final DateTime? simOfflineSince;
}

/// The decision table behind `getSmsSendingStatus`.
///
/// [routeAnswer] is whatever `sms_route(org)` returned and [canSendAnswer]
/// whatever `org_can_send(org, 'sms')` did; either is null when the call
/// failed, and anything of the wrong shape is treated the same way. The
/// database is asked first and the rows the owner can read are only the second
/// opinion -- the banner is a hint, and a hint that disagrees with the sender
/// is worse than none.
///
/// [gatewayHasToken] is the answer to `notification_has_credential` for
/// [activeSmsGateway]; a gateway with no token sends nothing whatever
/// `is_active` says. Pass `true` when it was not asked.
SmsSendingStatus resolveSmsSendingStatus({
  required Object? routeAnswer,
  required Object? canSendAnswer,
  required List<NotificationProvider> providers,
  required List<SmsModemDevice> modems,
  required bool simOnline,
  bool gatewayHasToken = true,
}) {
  final bool simConfigured = modems.any(
    (SmsModemDevice device) => device.isConfigured,
  );

  final SmsRoute? answered = SmsRoute.fromWire(routeAnswer);
  final SmsRoute route =
      answered ?? (simConfigured ? SmsRoute.sim : SmsRoute.gateway);

  bool canSend = canSendAnswer is bool
      ? canSendAnswer
      : route == SmsRoute.sim
      ? simConfigured
      : activeSmsGateway(providers) != null;

  // A gateway with no token sends nothing either, whatever is_active says.
  if (canSend && route == SmsRoute.gateway) {
    canSend = activeSmsGateway(providers) != null && gatewayHasToken;
  }

  DateTime? lastSeen;
  for (final SmsModemDevice device in modems) {
    final DateTime? seen = device.isConfigured
        ? device.modem?.lastSeenAt
        : null;
    if (seen != null && (lastSeen == null || seen.isAfter(lastSeen))) {
      lastSeen = seen;
    }
  }

  final bool simOffline = route == SmsRoute.sim && simConfigured && !simOnline;
  return SmsSendingStatus(
    route: route,
    routeGuessed: answered == null,
    canSend: canSend,
    simConfigured: simConfigured,
    simOffline: simOffline,
    simOfflineSince: simOffline ? lastSeen : null,
  );
}
