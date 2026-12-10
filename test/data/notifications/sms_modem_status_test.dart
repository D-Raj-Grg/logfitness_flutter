// What a SIM card says: why it is offline, its signal, today's count, and how
// a queued command and the gym's retry policy are read.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/sms_modem_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';

final DateTime _now = DateTime.utc(2026, 12, 11, 12);

SmsModemStatus _modem({
  bool enabled = true,
  bool paused = false,
  Duration? ago = const Duration(seconds: 30),
  String? sim = 'READY',
  String? reg = 'home',
}) => SmsModemStatus(
  deviceId: 'd-1',
  enabled: enabled,
  paused: paused,
  lastSeenAt: ago == null ? null : _now.subtract(ago),
  simState: sim,
  regState: reg,
);

void main() {
  test('offline reasons come in the console\'s order', () {
    String? why(SmsModemStatus? modem) => smsModemOfflineReason(modem, _now);

    expect(why(null), 'Never reported in');
    expect(why(_modem(enabled: false, paused: true)), 'Turned off here');
    expect(why(_modem(paused: true, ago: null)), 'Paused on the device');
    expect(why(_modem(ago: null, sim: null)), 'Never reported in');
    expect(
      why(_modem(ago: const Duration(minutes: 4), sim: null)),
      'Not heard from in over 3 minutes',
    );
    expect(why(_modem(sim: 'SIM PIN', reg: 'denied')), 'SIM: SIM PIN');
    expect(why(_modem(sim: null)), 'SIM: unknown');
    expect(why(_modem(reg: 'searching')), 'Network: searching');
    expect(why(_modem(reg: null)), 'Network: unknown');
    expect(why(_modem(reg: 'roaming')), isNull);
  });

  test('a disabled device is offline for that reason first', () {
    final SmsModemDevice device = SmsModemDevice(
      id: 'd-1',
      name: 'Desk',
      branchId: 'b-1',
      status: 'disabled',
      modem: _modem(),
    );
    expect(smsDeviceOnline(device, _now), isFalse);
    expect(smsDeviceOfflineReason(device, _now), 'Device is disabled');
  });

  test('signal bars and dBm', () {
    const Map<int?, int> bars = <int?, int>{
      null: 0,
      -1: 0,
      99: 0,
      1: 0,
      2: 1,
      9: 1,
      10: 2,
      14: 2,
      15: 3,
      19: 3,
      20: 4,
      31: 4,
    };
    bars.forEach((int? csq, int expected) {
      expect(smsSignalBars(csq), expected, reason: 'csq $csq');
    });
    expect(smsSignalDbm(0), -113);
    expect(smsSignalDbm(20), -73);
    expect(smsSignalDbm(99), isNull);
    expect(smsSignalDbm(-1), isNull);
    expect(smsSignalDbm(null), isNull);
  });

  test('yesterday\'s counter reads as nothing sent', () {
    const SmsModemStatus modem = SmsModemStatus(
      deviceId: 'd-1',
      enabled: true,
      paused: false,
      sentToday: 40,
      sentDay: '2026-12-10',
    );
    expect(smsSentTodayFor(modem, '2026-12-10'), 40);
    expect(smsSentTodayFor(modem, '2026-12-11'), 0);
  });

  test('a command queued for over ten minutes has expired', () {
    DeviceCommand read(String status, Duration age) => DeviceCommand.fromRow(
      <String, dynamic>{
        'id': 'c-1',
        'status': status,
        'created_at': _now.subtract(age).toIso8601String(),
      },
      kind: DeviceCommandKind.restartSim,
      now: _now,
    );

    expect(
      read('queued', const Duration(minutes: 9)).status,
      DeviceCommandStatus.queued,
    );
    expect(
      read('queued', const Duration(minutes: 11)).status,
      DeviceCommandStatus.expired,
    );
    expect(
      read('picked', const Duration(minutes: 11)).status,
      DeviceCommandStatus.picked,
    );
  });

  test('retry policy: odd values read as the defaults', () {
    SmsSendingSettings read(Object? retry, Object? hours) =>
        SmsSendingSettings.fromRow(<String, dynamic>{
          'settings': <String, dynamic>{
            'sms_retry_max': retry,
            'sms_give_up_hours': hours,
          },
          'timezone': 'UTC',
        });

    expect((read(7, 48).retryMax, read(7, 48).giveUpHours), (7, 48));
    expect((read(0, 73).retryMax, read(0, 73).giveUpHours), (4, 24));
    expect((read('5', 1.5).retryMax, read('5', 1.5).giveUpHours), (4, 24));
    expect(read(1, 1).timezone, 'UTC');
    expect(SmsSendingSettings.fromRow(null).retryMax, 4);
  });

  test('only a lost reply leaves a write in doubt', () {
    expect(
      smsWriteMayHaveRun(const AppFailure(FailureKind.offline, 'x')),
      isTrue,
    );
    expect(
      smsWriteMayHaveRun(const AppFailure(FailureKind.unknown, 'x')),
      isTrue,
    );
    expect(
      smsWriteMayHaveRun(const AppFailure(FailureKind.refused, 'x')),
      isFalse,
    );
  });
}
