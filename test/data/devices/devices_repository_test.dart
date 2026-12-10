// The real DevicesRepository over a SupabaseClient whose HTTP layer is a fake:
// what is asked for, and what comes back.
//
// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logfitness_flutter/data/devices/device.dart';
import 'package:logfitness_flutter/data/devices/devices_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/settings/devices/device_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _CannedHttp extends http.BaseClient {
  _CannedHttp(this.body, {this.status = 200});

  final int status;
  final Object? body;
  final List<http.Request> requests = <http.Request>[];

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

  Map<String, dynamic> get sent =>
      jsonDecode(requests.single.body) as Map<String, dynamic>;
}

DevicesRepository _repository(_CannedHttp http) => DevicesRepository(
  SupabaseClient('http://localhost:54321', 'anon-key', httpClient: http),
);

Map<String, Object?> _row({String status = 'active'}) => <String, Object?>{
  'id': 'd1',
  'branch_id': 'b1',
  'name': 'Front door',
  'key_prefix': 'lgd_abcd',
  'status': status,
  'last_seen_at': null,
  'created_at': '2026-12-01T00:00:00Z',
  'sms_modem': true,
};

Future<AppFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on AppFailure catch (failure) {
    return failure;
  }
  fail('expected the call to throw an AppFailure');
}

void main() {
  test('the list names its columns, never key_hash, ascending', () async {
    final canned = _CannedHttp(<Object>[_row()]);

    final devices = await _repository(canned).listDevices();

    final query = canned.requests.single.url.queryParameters;
    expect(
      query['select']!.replaceAll(' ', '').split(','),
      Device.columns.replaceAll(' ', '').split(','),
    );
    expect(query['select'], isNot(contains('key_hash')));
    expect(query['order'], startsWith('name.asc'));
    expect(query.containsKey('branch_id'), isFalse);
    expect(devices.single.name, 'Front door');
    expect(devices.single.isActive, isTrue);
    expect(devices.single.smsModem, isTrue);
    expect(devices.single.lastSeenAt, isNull);
  });

  test('a non-owner asks for their own branches only', () async {
    final canned = _CannedHttp(<Object>[]);

    await _repository(canned).listDevices(branchIds: <String>{'b1', 'b2'});

    final filter = canned.requests.single.url.queryParameters['branch_id']!;
    expect(filter, startsWith('in.('));
    expect(filter, allOf(contains('b1'), contains('b2')));
  });

  test('an unknown status reads as disabled', () async {
    final canned = _CannedHttp(<Object>[_row(status: 'retired')]);

    final devices = await _repository(canned).listDevices();

    expect(devices.single.status, DeviceStatus.disabled);
  });

  test('register sends the trimmed name and returns the key', () async {
    final canned = _CannedHttp(<String, Object>{
      'device_id': 'd1',
      'name': 'Front door',
      'key': 'lgd_secret',
    });

    final result = await _repository(
      canned,
    ).registerDevice(branchId: 'b1', name: '  Front door ');

    expect(canned.sent, <String, Object>{
      'p_branch_id': 'b1',
      'p_name': 'Front door',
    });
    expect(result.name, 'Front door');
    expect(result.key, 'lgd_secret');
  });

  test('rename and status each omit the other argument', () async {
    final rename = _CannedHttp(<String, Object>{});
    await _repository(rename).rename('d1', 'Back door');
    expect(rename.sent, <String, Object>{
      'p_device_id': 'd1',
      'p_name': 'Back door',
    });

    final status = _CannedHttp(<String, Object>{});
    await _repository(status).setStatus('d1', DeviceStatus.disabled);
    expect(status.sent, <String, Object>{
      'p_device_id': 'd1',
      'p_status': 'disabled',
    });
  });

  test('the SIM modem hands back a key only when it sends one', () async {
    final first = _CannedHttp(<String, Object>{'id': 'd1', 'key': 'lgd_new'});
    expect(await _repository(first).setSmsModem('d1', on: true), 'lgd_new');
    expect(first.sent, <String, Object>{'p_device_id': 'd1', 'p_on': true});

    final again = _CannedHttp(<String, Object>{'id': 'd1'});
    expect(await _repository(again).setSmsModem('d1', on: true), isNull);
  });

  test('a rotate answered without a key counts as a lost reply', () async {
    final failure = await _failureOf(
      _repository(_CannedHttp(<String, Object>{})).rotateKey('d1'),
    );

    expect(deviceReplyLost(failure), isTrue);
    expect(failure.cause, isNull);
  });

  test(
    "the database's sentence passes through and is not a lost reply",
    () async {
      final failure = await _failureOf(
        _repository(
          _CannedHttp(<String, Object?>{
            'code': '23505',
            'message': 'A device called Front door already exists',
          }, status: 409),
        ).rename('d1', 'Front door'),
      );

      expect(deviceReplyLost(failure), isFalse);
      expect(
        deviceErrorMessage(failure, 'fallback'),
        'A device called Front door already exists',
      );
    },
  );

  test('the name rule', () {
    expect(deviceNameError('  '), 'Name the reader, e.g. "Front door"');
    expect(deviceNameError('a' * 61), 'Keep the name to 60 characters');
    expect(deviceNameError(' ${'a' * 60} '), isNull);
  });
}
