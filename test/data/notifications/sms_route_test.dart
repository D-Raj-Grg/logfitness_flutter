// The decision table behind the delivery log's route banner, checked against
// the console's `getSmsSendingStatus` and `smsModemOnline`.
//
// The banner is a hint that must never take a screen down, so what matters is
// the way each input degrades: an RPC that failed, an RPC that answered
// something odd, a gateway with no token, a modem that has never reported.
// Every case below is one of those, not a happy path restated.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';

final DateTime _now = DateTime.utc(2026, 12, 10, 12);

SmsModemStatus _modem({
  bool enabled = true,
  bool paused = false,
  DateTime? lastSeenAt,
  String? simState = 'READY',
  String? regState = 'home',
}) => SmsModemStatus(
  deviceId: 'device-1',
  enabled: enabled,
  paused: paused,
  lastSeenAt: lastSeenAt ?? _now.subtract(const Duration(seconds: 30)),
  simState: simState,
  regState: regState,
);

SmsModemDevice _device({
  String id = 'device-1',
  String status = 'active',
  SmsModemStatus? modem,
  bool noModem = false,
}) => SmsModemDevice(
  id: id,
  name: 'Front gate',
  branchId: 'branch-1',
  status: status,
  modem: noModem ? null : (modem ?? _modem()),
);

NotificationProvider _gateway({
  String id = 'gw-1',
  String channel = 'sms',
  bool isActive = true,
}) => NotificationProvider.fromJson(<String, dynamic>{
  'id': id,
  'org_id': 'org-1',
  'channel': channel,
  'provider': 'sparrow_sms',
  'is_active': isActive,
  'created_at': '2026-09-01T00:00:00+00:00',
  'updated_at': '2026-09-01T00:00:00+00:00',
});

void main() {
  group('smsModemOnline', () {
    test('a healthy modem seen a moment ago is online', () {
      expect(smsModemOnline(_modem(), _now), isTrue);
      expect(smsModemOnline(_modem(regState: 'roaming'), _now), isTrue);
    });

    test('every way of not being online', () {
      expect(smsModemOnline(null, _now), isFalse, reason: 'no row yet');
      expect(smsModemOnline(_modem(enabled: false), _now), isFalse);
      expect(smsModemOnline(_modem(paused: true), _now), isFalse);
      expect(smsModemOnline(_modem(simState: 'PIN'), _now), isFalse);
      expect(smsModemOnline(_modem(simState: null), _now), isFalse);
      expect(smsModemOnline(_modem(regState: 'searching'), _now), isFalse);
      expect(smsModemOnline(_modem(regState: null), _now), isFalse);
    });

    test('three minutes is the line: exactly on it is still online', () {
      DateTime seen(Duration ago) => _now.subtract(ago);
      expect(
        smsModemOnline(
          _modem(lastSeenAt: seen(const Duration(minutes: 3))),
          _now,
        ),
        isTrue,
      );
      expect(
        smsModemOnline(
          _modem(lastSeenAt: seen(const Duration(minutes: 3, seconds: 1))),
          _now,
        ),
        isFalse,
      );
    });

    test('a modem that never reported is offline, not a crash', () {
      const SmsModemStatus never = SmsModemStatus(
        deviceId: 'device-1',
        enabled: true,
        paused: false,
        simState: 'READY',
        regState: 'home',
      );
      expect(smsModemOnline(never, _now), isFalse);
    });
  });

  group('SmsModemDevice', () {
    test('is configured only when active and its modem is enabled', () {
      expect(_device().isConfigured, isTrue);
      expect(_device(status: 'disabled').isConfigured, isFalse);
      expect(_device(modem: _modem(enabled: false)).isConfigured, isFalse);
      // Flagged as a modem but never heard from: not set up yet.
      expect(_device(noModem: true).isConfigured, isFalse);
    });

    test('rows decode, and a missing modem row stays null', () {
      final SmsModemDevice device = SmsModemDevice.fromRow(<String, dynamic>{
        'id': 'd-1',
        'name': 'Reception',
        'branch_id': 'b-1',
        'status': 'active',
      });
      expect(device.name, 'Reception');
      expect(device.modem, isNull);

      final SmsModemStatus modem = SmsModemStatus.fromRow(<String, dynamic>{
        'device_id': 'd-1',
        'enabled': true,
        'paused': false,
        'last_seen_at': '2026-12-10T11:59:30+00:00',
        'sim_state': 'READY',
        'reg_state': 'home',
      });
      expect(modem.lastSeenAt, DateTime.utc(2026, 12, 10, 11, 59, 30));
      expect(smsModemOnline(modem, _now), isTrue);
    });
  });

  group('resolveSmsSendingStatus: the route', () {
    test('the database\'s answer wins over what the rows suggest', () {
      // A SIM is set up and online, but the owner chose the gateway.
      final SmsSendingStatus status = resolveSmsSendingStatus(
        routeAnswer: 'gateway',
        canSendAnswer: true,
        providers: <NotificationProvider>[_gateway()],
        modems: <SmsModemDevice>[_device()],
        simOnline: true,
      );
      expect(status.route, SmsRoute.gateway);
      expect(status.simOffline, isFalse, reason: 'a gateway org has no SIM');
    });

    test('a route that was not read is marked as a guess', () {
      bool guessed(Object? answer) => resolveSmsSendingStatus(
        routeAnswer: answer,
        canSendAnswer: true,
        providers: const <NotificationProvider>[],
        modems: <SmsModemDevice>[_device()],
        simOnline: true,
      ).routeGuessed;
      expect(guessed(null), isTrue);
      expect(guessed('carrier_pigeon'), isTrue);
      expect(guessed('sim'), isFalse);
    });

    test('a failed or odd answer falls back to the rows', () {
      for (final Object? answer in <Object?>[null, 'carrier_pigeon', 7]) {
        expect(
          resolveSmsSendingStatus(
            routeAnswer: answer,
            canSendAnswer: null,
            providers: const <NotificationProvider>[],
            modems: <SmsModemDevice>[_device()],
            simOnline: true,
          ).route,
          SmsRoute.sim,
          reason: '$answer with a SIM set up',
        );
        expect(
          resolveSmsSendingStatus(
            routeAnswer: answer,
            canSendAnswer: null,
            providers: const <NotificationProvider>[],
            modems: const <SmsModemDevice>[],
            simOnline: false,
          ).route,
          SmsRoute.gateway,
          reason: '$answer with no SIM',
        );
      }
    });
  });

  group('resolveSmsSendingStatus: can it send', () {
    test('the database\'s answer wins', () {
      expect(
        resolveSmsSendingStatus(
          routeAnswer: 'sim',
          canSendAnswer: false,
          providers: const <NotificationProvider>[],
          modems: <SmsModemDevice>[_device()],
          simOnline: true,
        ).canSend,
        isFalse,
      );
      expect(
        resolveSmsSendingStatus(
          routeAnswer: 'sim',
          canSendAnswer: true,
          providers: const <NotificationProvider>[],
          modems: const <SmsModemDevice>[],
          simOnline: false,
        ).canSend,
        isTrue,
      );
    });

    test('with no answer, the SIM route needs a modem set up', () {
      expect(
        resolveSmsSendingStatus(
          routeAnswer: 'sim',
          canSendAnswer: null,
          providers: <NotificationProvider>[_gateway()],
          modems: const <SmsModemDevice>[],
          simOnline: false,
        ).canSend,
        isFalse,
        reason: 'a gateway does not help a SIM-route org',
      );
      expect(
        resolveSmsSendingStatus(
          routeAnswer: 'sim',
          canSendAnswer: 'yes',
          providers: const <NotificationProvider>[],
          modems: <SmsModemDevice>[_device()],
          simOnline: true,
        ).canSend,
        isTrue,
        reason: 'a non-boolean answer is no answer',
      );
    });

    test('with no answer, the gateway route needs an active sms gateway', () {
      bool canSend(List<NotificationProvider> providers) =>
          resolveSmsSendingStatus(
            routeAnswer: 'gateway',
            canSendAnswer: null,
            providers: providers,
            modems: <SmsModemDevice>[_device()],
            simOnline: true,
          ).canSend;

      expect(canSend(<NotificationProvider>[_gateway()]), isTrue);
      expect(canSend(const <NotificationProvider>[]), isFalse);
      expect(
        canSend(<NotificationProvider>[_gateway(isActive: false)]),
        isFalse,
      );
      expect(
        canSend(<NotificationProvider>[_gateway(channel: 'email')]),
        isFalse,
      );
    });

    test(
      'a gateway with no token sends nothing, whatever the database says',
      () {
        expect(
          resolveSmsSendingStatus(
            routeAnswer: 'gateway',
            canSendAnswer: true,
            providers: <NotificationProvider>[_gateway()],
            modems: const <SmsModemDevice>[],
            simOnline: false,
            gatewayHasToken: false,
          ).canSend,
          isFalse,
        );
      },
    );

    test('the database saying yes to a gateway nobody can see is no', () {
      // A manager reads an empty `notification_providers` (RLS, owner-only).
      expect(
        resolveSmsSendingStatus(
          routeAnswer: 'gateway',
          canSendAnswer: true,
          providers: const <NotificationProvider>[],
          modems: const <SmsModemDevice>[],
          simOnline: false,
        ).canSend,
        isFalse,
      );
    });

    test('the token check never affects the SIM route', () {
      expect(
        resolveSmsSendingStatus(
          routeAnswer: 'sim',
          canSendAnswer: true,
          providers: <NotificationProvider>[_gateway()],
          modems: <SmsModemDevice>[_device()],
          simOnline: true,
          gatewayHasToken: false,
        ).canSend,
        isTrue,
      );
    });
  });

  group('resolveSmsSendingStatus: the SIM being away', () {
    SmsSendingStatus sim({
      required List<SmsModemDevice> modems,
      required bool online,
      String route = 'sim',
    }) => resolveSmsSendingStatus(
      routeAnswer: route,
      canSendAnswer: true,
      providers: const <NotificationProvider>[],
      modems: modems,
      simOnline: online,
    );

    test('online means nothing to say', () {
      final SmsSendingStatus status = sim(
        modems: <SmsModemDevice>[_device()],
        online: true,
      );
      expect(status.simConfigured, isTrue);
      expect(status.simOffline, isFalse);
      expect(status.simOfflineSince, isNull);
    });

    test('offline says since when, from the most recent heartbeat', () {
      final DateTime older = DateTime.utc(2026, 12, 10, 8);
      final DateTime newer = DateTime.utc(2026, 12, 10, 9, 30);
      final SmsSendingStatus status = sim(
        modems: <SmsModemDevice>[
          _device(
            id: 'a',
            modem: _modem(lastSeenAt: older),
          ),
          _device(
            id: 'b',
            modem: _modem(lastSeenAt: newer),
          ),
        ],
        online: false,
      );
      expect(status.simOffline, isTrue);
      expect(status.simOfflineSince, newer);
    });

    test('a modem that never reported is offline with no time to give', () {
      final SmsSendingStatus status = sim(
        modems: <SmsModemDevice>[
          _device(
            modem: const SmsModemStatus(
              deviceId: 'device-1',
              enabled: true,
              paused: false,
            ),
          ),
        ],
        online: false,
      );
      expect(status.simOffline, isTrue);
      expect(status.simOfflineSince, isNull);
    });

    test('a disabled device is not a SIM that is set up', () {
      final SmsSendingStatus status = sim(
        modems: <SmsModemDevice>[_device(status: 'disabled')],
        online: false,
      );
      expect(status.simConfigured, isFalse);
      expect(status.simOffline, isFalse);
    });

    test('the gateway route is never "SIM offline"', () {
      final SmsSendingStatus status = sim(
        modems: <SmsModemDevice>[_device()],
        online: false,
        route: 'gateway',
      );
      expect(status.simOffline, isFalse);
      expect(status.simOfflineSince, isNull);
    });
  });

  test('anySimOnline wants an active device with an online modem', () {
    expect(anySimOnline(<SmsModemDevice>[_device()], _now), isTrue);
    expect(
      anySimOnline(<SmsModemDevice>[_device(status: 'disabled')], _now),
      isFalse,
    );
    expect(
      anySimOnline(<SmsModemDevice>[
        _device(modem: _modem(paused: true)),
      ], _now),
      isFalse,
    );
    expect(anySimOnline(const <SmsModemDevice>[], _now), isFalse);
  });
}
