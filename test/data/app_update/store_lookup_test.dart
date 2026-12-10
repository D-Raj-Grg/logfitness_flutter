import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/app_update/store_lookup.dart';

String _answer(String version, {String bundleId = appStoreBundleId}) =>
    '\n\n{"resultCount":1,"results":[{"bundleId":"$bundleId",'
    '"version":"$version"}]}\n';

const String _empty = '{"resultCount":0,"results":[]}';

void main() {
  group('isNewerVersion', () {
    test('compares number by number, not as text', () {
      expect(isNewerVersion('2.10', '2.9.0'), isTrue);
      expect(isNewerVersion('2.0.1', '2.0.0'), isTrue);
      expect(isNewerVersion('3.0', '2.9.9'), isTrue);
    });

    test('a two-part listing equals a three-part bundle', () {
      expect(isNewerVersion('1.6', '1.6.0'), isFalse);
      expect(isNewerVersion('1.6.0', '1.6'), isFalse);
      expect(isNewerVersion('2.0', '2.0.0+16'), isFalse);
    });

    test('a build ahead of the store is not offered an update', () {
      expect(isNewerVersion('1.6', '2.0.0'), isFalse);
    });

    test('what cannot be read is never an update', () {
      for (final String bad in <String>['', 'x', '2..1', '2.0-beta', '-1']) {
        expect(isNewerVersion(bad, '1.0.0'), isFalse, reason: bad);
        expect(isNewerVersion('9.0', bad), isFalse, reason: bad);
      }
    });
  });

  group('parseLookupVersion', () {
    test('reads this app out of an answer', () {
      expect(parseLookupVersion(_answer('1.6')), '1.6');
    });

    test('is null for no results and for anything unexpected', () {
      for (final String body in <String>[
        _empty,
        '',
        '<html>',
        '[]',
        '{}',
        '{"results":"no"}',
        '{"results":[1]}',
        _answer('soon'),
        _answer('9.0', bundleId: 'com.someone.else'),
      ]) {
        expect(parseLookupVersion(body), isNull, reason: body);
      }
    });
  });

  group('fetchStoreVersion', () {
    test('asks with the bundle id, storefront and cache-buster only', () async {
      final List<Uri> asked = <Uri>[];
      final String? version = await fetchStoreVersion(
        stamp: 7,
        read: (Uri url) async {
          asked.add(url);
          return _answer('2.1');
        },
      );
      expect(version, '2.1');
      expect(asked.single.toString(), startsWith('https://itunes.apple.com/'));
      expect(asked.single.queryParameters, <String, String>{
        'bundleId': 'com.gymtross.app',
        'country': 'np',
        't': '7',
      });
    });

    test('tries another storefront when the first has nothing', () async {
      final List<String?> asked = <String?>[];
      final String? version = await fetchStoreVersion(
        read: (Uri url) async {
          asked.add(url.queryParameters['country']);
          return asked.length == 1 ? _empty : _answer('2.1');
        },
      );
      expect(version, '2.1');
      expect(asked, <String>['np', 'us']);
    });

    test('is null when every storefront is empty', () async {
      expect(await fetchStoreVersion(read: (_) async => _empty), isNull);
    });

    test('is null, not an error, when offline', () async {
      expect(
        await fetchStoreVersion(
          read: (_) async => throw const SocketException('offline'),
        ),
        isNull,
      );
    });

    test('gives up on an answer that does not come', () async {
      expect(
        await fetchStoreVersion(
          read: (_) => Completer<String>().future,
          timeout: const Duration(milliseconds: 10),
        ),
        isNull,
      );
    });
  });
}
