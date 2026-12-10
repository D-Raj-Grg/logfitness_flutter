// Which road SMS takes for this gym, and whether anything is on it.
//
// Dart twin of three things in the console: the `SmsSendingStatus` type and the
// rule inside `getSmsSendingStatus` (`lib/db/notifications.ts`), the
// `SmsModemDevice` / `SmsModemStatus` shapes (`lib/db/sms-modem.ts`) and
// `smsModemOnline` (`lib/notifications/sms-modem.ts`).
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

/// The slice of an `sms_modems` row that decides "online" and "set up".
///
/// The console's type carries twenty more columns (signal, balance, forwarding,
/// pacing) for the SIM Phone page, which is console-only. This build asks for
/// the six it can act on.
@immutable
class SmsModemStatus {
  const SmsModemStatus({
    required this.deviceId,
    required this.enabled,
    required this.paused,
    this.lastSeenAt,
    this.simState,
    this.regState,
  });

  factory SmsModemStatus.fromRow(Map<String, dynamic> row) {
    final Object? seen = row['last_seen_at'];
    return SmsModemStatus(
      deviceId: row['device_id'] as String,
      enabled: row['enabled'] == true,
      paused: row['paused'] == true,
      lastSeenAt: seen is String ? DateTime.tryParse(seen) : null,
      simState: row['sim_state'] as String?,
      regState: row['reg_state'] as String?,
    );
  }

  /// Columns read from `sms_modems`.
  static const String columns =
      'device_id, enabled, paused, last_seen_at, sim_state, reg_state';

  final String deviceId;
  final bool enabled;
  final bool paused;
  final DateTime? lastSeenAt;
  final String? simState;
  final String? regState;
}

/// A device flagged as carrying a SIM, with its modem row once it has reported.
@immutable
class SmsModemDevice {
  const SmsModemDevice({
    required this.id,
    required this.name,
    required this.branchId,
    required this.status,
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
      modem: modem,
    );
  }

  /// Columns read from `devices`.
  static const String columns = 'id, name, branch_id, status';

  final String id;
  final String name;
  final String branchId;

  /// `active` or `disabled` (`device_status`). Text here, as the console has
  /// it: the only thing asked of it is "is it active".
  final String status;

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
  });

  /// The effective route: the owner's setting, or the database's default.
  final SmsRoute route;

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

  final SmsRoute route =
      SmsRoute.fromWire(routeAnswer) ??
      (simConfigured ? SmsRoute.sim : SmsRoute.gateway);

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
    canSend: canSend,
    simConfigured: simConfigured,
    simOffline: simOffline,
    simOfflineSince: simOffline ? lastSeen : null,
  );
}
