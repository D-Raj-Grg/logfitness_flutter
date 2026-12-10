// What the SIM writes put on the wire, over a real SupabaseClient whose HTTP
// layer is a fake.
//
// `http` is not a direct dependency (it comes with supabase_flutter, which takes
// its client as an argument).
// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logfitness_flutter/data/notifications/sms_modem_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _CannedHttp extends http.BaseClient {
  _CannedHttp([this.status = 200, this.body = const <String, Object?>{}]);

  final int status;
  final Object? body;
  final List<http.Request> requests = <http.Request>[];

  Map<String, dynamic> get sent =>
      jsonDecode(requests.last.body) as Map<String, dynamic>;
  String get function => requests.last.url.pathSegments.last;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request as http.Request);
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(jsonEncode(body))),
      status,
      request: request,
      headers: <String, String>{'content-type': 'application/json'},
    );
  }
}

SmsModemRepository _repository(_CannedHttp client) => SmsModemRepository(
  SupabaseClient('http://localhost:54321', 'anon-key', httpClient: client),
);

void main() {
  test('the route and retry policy go through set_org_setting', () async {
    final _CannedHttp client = _CannedHttp();
    final SmsModemRepository repository = _repository(client);

    await repository.setSmsRoute(SmsRoute.gateway);
    expect(client.function, 'set_org_setting');
    expect(client.sent, <String, dynamic>{
      '_key': 'sms_route',
      '_value': 'gateway',
    });

    await repository.setSmsRetryMax(6);
    expect(client.sent, <String, dynamic>{
      '_key': 'sms_retry_max',
      '_value': 6,
    });

    await repository.setSmsGiveUpHours(48);
    expect(client.sent, <String, dynamic>{
      '_key': 'sms_give_up_hours',
      '_value': 48,
    });
  });

  test('modem settings omit what did not change and the fallbacks', () async {
    final _CannedHttp client = _CannedHttp();
    final SmsModemRepository repository = _repository(client);

    await repository.updateSmsModemSettings('d-1', enabled: false);
    expect(client.function, 'update_sms_modem_settings');
    expect(client.sent, <String, dynamic>{
      'p_device_id': 'd-1',
      'p_enabled': false,
    });

    // A blank balance code is sent, as '', which clears it.
    await repository.updateSmsModemSettings(
      'd-1',
      balanceUssd: '',
      networkPauseMin: 0,
    );
    expect(client.sent, <String, dynamic>{
      'p_device_id': 'd-1',
      'p_balance_ussd': '',
      'p_network_pause_min': 0,
    });
  });

  test('commands carry arguments only for a test SMS', () async {
    final _CannedHttp client = _CannedHttp(200, <String, Object?>{
      'id': 'c-1',
      'command': 'test_sms',
      'status': 'queued',
    });
    final SmsModemRepository repository = _repository(client);

    final DeviceCommand queued = await repository.queueDeviceCommand(
      'd-1',
      DeviceCommandKind.testSms,
      to: '+977 981-234 5678',
      body: '  Hello  ',
    );
    expect(queued.id, 'c-1');
    expect(client.function, 'queue_device_command');
    expect(client.sent, <String, dynamic>{
      'p_device_id': 'd-1',
      'p_command': 'test_sms',
      'p_args': <String, dynamic>{'to': '+9779812345678', 'body': 'Hello'},
    });

    await repository.queueDeviceCommand('d-1', DeviceCommandKind.restartDevice);
    expect(client.sent, <String, dynamic>{
      'p_device_id': 'd-1',
      'p_command': 'restart_device',
      'p_args': <String, dynamic>{},
    });
  });

  test('a fast phone clock does not expire what was just queued', () async {
    // `created_at` far in the past of this clock is the same thing as a clock
    // running ahead of the server's.
    final SmsModemRepository repository = _repository(
      _CannedHttp(200, <String, Object?>{
        'id': 'c-1',
        'status': 'queued',
        'created_at': '2020-01-01T00:00:00Z',
      }),
    );

    final DeviceCommand queued = await repository.queueDeviceCommand(
      'd-1',
      DeviceCommandKind.testSms,
      to: '9812345678',
      body: 'Hello',
    );
    expect(queued.status, DeviceCommandStatus.queued);
  });

  test('a polled row is not aged by its created_at', () async {
    final SmsModemRepository repository = _repository(
      _CannedHttp(200, <Map<String, Object?>>[
        <String, Object?>{
          'id': 'c-1',
          'status': 'queued',
          'created_at': '2020-01-01T00:00:00Z',
        },
      ]),
    );

    final DeviceCommand? read = await repository.readDeviceCommand(
      'c-1',
      DeviceCommandKind.testSms,
    );
    expect(read!.status, DeviceCommandStatus.queued);
  });

  test('the pending test SMS is the newest open one for the device', () async {
    final _CannedHttp client = _CannedHttp(200, <Map<String, Object?>>[
      <String, Object?>{
        'id': 'c-9',
        'status': 'queued',
        'created_at': '2020-01-01T00:00:00Z',
      },
    ]);

    final DeviceCommand? pending = await _repository(
      client,
    ).readPendingTestSms('d-1');

    expect(pending!.id, 'c-9');
    expect(pending.status, DeviceCommandStatus.queued);
    final Uri url = client.requests.single.url;
    expect(url.pathSegments.last, 'device_commands');
    expect(url.queryParameters['device_id'], 'eq.d-1');
    expect(url.queryParameters['command'], 'eq.test_sms');
    expect(url.queryParameters['status'], contains('queued'));
    expect(url.queryParameters['status'], contains('picked'));
    expect(url.queryParameters['order'], startsWith('created_at.desc'));
    expect(url.queryParameters['limit'], '1');
    expect(url.queryParameters['created_at'], startsWith('gte.'));
  });

  test('a refusal keeps the database\'s sentence', () async {
    final SmsModemRepository repository = _repository(
      _CannedHttp(403, <String, Object?>{
        'code': '42501',
        'message': 'Only the owner can change gym preferences',
      }),
    );

    try {
      await repository.setSmsRoute(SmsRoute.sim);
      fail('expected a refusal');
    } on AppFailure catch (failure) {
      expect(failure.message, 'Only the owner can change gym preferences');
      expect(smsWriteMayHaveRun(failure), isFalse);
    }
  });
}
