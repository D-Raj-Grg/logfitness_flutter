// The real PhoneRepository, over a real SupabaseClient whose HTTP layer is a
// fake: what the app sends, and what a refusal from the database becomes on
// the way back.
//
// The point of going this far down is `mapError`. It turns every Postgres
// `42501` into one generic line, and the Phone RPCs raise refusals worded for
// the desk ("Only the owner can change who gets offers"). A test that hands the
// controller a ready-made `AppFailure` proves nothing about that; this one makes
// PostgREST answer 403 with the body Postgres produces and reads the failure
// that comes out of the repository.
//
// `http` is not a direct dependency (it comes with supabase_flutter, which takes
// its client as an argument); it is imported here for the one fake that needs it.
// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Answers every request with one canned response and remembers the request.
class _CannedHttp extends http.BaseClient {
  _CannedHttp(this.status, this.body);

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
}

/// What PostgREST answers when a function raises `insufficient_privilege`.
Map<String, Object?> _refusal(String message) => <String, Object?>{
  'code': '42501',
  'details': null,
  'hint': null,
  'message': message,
};

PhoneRepository _repository(_CannedHttp http) => PhoneRepository(
  SupabaseClient('http://localhost:54321', 'anon-key', httpClient: http),
);

Future<AppFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on AppFailure catch (failure) {
    return failure;
  }
  fail('expected the call to throw an AppFailure');
}

void main() {
  group('a refusal from an RPC keeps the sentence the database wrote', () {
    test('phone_set_opt_out, for a manager', () async {
      final repository = _repository(
        _CannedHttp(403, _refusal('Only the owner can change who gets offers')),
      );

      final failure = await _failureOf(
        repository.phoneSetOptOut('9812345678', out: true),
      );

      expect(failure.kind, FailureKind.refused);
      expect(failure.isRefusal, isTrue);
      expect(failure.code, '42501');
      expect(failure.message, 'Only the owner can change who gets offers');
      expect(failure.cause, isA<PostgrestException>());
    });

    test('phone_send, for a front desk', () async {
      final repository = _repository(
        _CannedHttp(
          403,
          _refusal('Only the owner or a manager can use the phone'),
        ),
      );

      final failure = await _failureOf(
        repository.phoneSend('9812345678', 'Hi'),
      );

      expect(failure.isRefusal, isTrue);
      expect(failure.message, 'Only the owner or a manager can use the phone');
    });

    test('every read RPC does the same', () async {
      const sentence = 'Only the owner or a manager can use the phone';
      for (final call in <Future<Object?> Function(PhoneRepository)>[
        (r) => r.phoneConversations(),
        (r) => r.phoneThread('9812345678'),
        (r) => r.phoneMarkRead('9812345678'),
        (r) => r.phoneMarkCallsSeen(),
        (r) => r.phoneUnreadCounts(),
      ]) {
        final failure = await _failureOf(
          call(_repository(_CannedHttp(403, _refusal(sentence)))),
        );
        expect(failure.message, sentence);
        expect(failure.isRefusal, isTrue);
      }
    });

    test(
      'but the database\'s internals are not a sentence for a person',
      () async {
        final repository = _repository(
          _CannedHttp(
            403,
            _refusal('permission denied for function phone_send'),
          ),
        );

        final failure = await _failureOf(
          repository.phoneSend('9812345678', 'Hi'),
        );

        expect(failure.isRefusal, isTrue);
        expect(failure.message, startsWith('The database refused that.'));
      },
    );
  });

  group('a table read keeps the generic refusal', () {
    test('sms_opt_outs', () async {
      final repository = _repository(
        _CannedHttp(403, _refusal('permission denied for table sms_opt_outs')),
      );

      final failure = await _failureOf(repository.listSmsOptOuts());

      expect(failure.isRefusal, isTrue);
      expect(failure.message, startsWith('The database refused that.'));
    });

    test('sim_calls', () async {
      final repository = _repository(
        _CannedHttp(403, _refusal('permission denied for table sim_calls')),
      );

      final failure = await _failureOf(repository.listSimCalls());

      expect(failure.isRefusal, isTrue);
      expect(failure.message, startsWith('The database refused that.'));
    });
  });

  group('what is sent', () {
    test('phone_set_opt_out takes p_msisdn and p_out', () async {
      final http = _CannedHttp(200, null);
      await _repository(http).phoneSetOptOut('9812345678', out: false);

      expect(http.requests.single.url.path, '/rest/v1/rpc/phone_set_opt_out');
      expect(jsonDecode(http.requests.single.body), <String, Object?>{
        'p_msisdn': '9812345678',
        'p_out': false,
      });
    });

    test(
      'phone_send takes p_to and p_body, and reads the queued row',
      () async {
        final http = _CannedHttp(200, <String, Object?>{
          'id': 'n-1',
          'status': 'queued',
          'to': '9812345678',
        });
        final sent = await _repository(http).phoneSend('9812345678', 'Hi');

        expect(http.requests.single.url.path, '/rest/v1/rpc/phone_send');
        expect(jsonDecode(http.requests.single.body), <String, Object?>{
          'p_to': '9812345678',
          'p_body': 'Hi',
        });
        expect(sent.to, '9812345678');
      },
    );

    test('phone_unread_counts is read as sms and calls', () async {
      final counts = await _repository(
        _CannedHttp(200, <String, Object?>{'sms': 2, 'calls': 1}),
      ).phoneUnreadCounts();

      expect(counts, isA<PhoneUnreadCounts>());
      expect(counts.total, 3);
    });
  });
}
