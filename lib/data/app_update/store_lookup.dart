// What version the App Store is offering, from Apple's public iTunes Lookup
// API. The request carries the app's bundle id, a storefront and a
// cache-buster, and nothing about the person or the phone.
//
// iOS only. Android has no public listing to ask (docs/RELEASE.md: Play
// internal testing at most), so nothing is checked there.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const String appStoreBundleId = 'com.gymtross.app';

/// No storefront in the path: Apple sends each phone to its own.
const String appStoreUrl = 'https://apps.apple.com/app/id6810993707';

/// The home storefront first, then one to fall back on when it answers with no
/// results. The version is the same in every storefront.
const List<String> lookupStorefronts = <String>['np', 'us'];

const Duration lookupTimeout = Duration(seconds: 8);

/// Reads a URL's body, throwing on anything but a success.
typedef HttpRead = Future<String> Function(Uri url);

/// [stamp] makes the URL new, because Apple's CDN holds an answer for a day
/// and would go on naming the old version after a release.
Uri lookupUri(String storefront, int stamp) =>
    Uri.https('itunes.apple.com', '/lookup', <String, String>{
      'bundleId': appStoreBundleId,
      'country': storefront,
      't': '$stamp',
    });

/// `1.6` or `2.0.0` as numbers, ignoring a `+build` suffix. Null for anything
/// else, so that an answer nobody can compare never reads as an update.
List<int>? parseVersion(String version) {
  final List<String> parts = version.split('+').first.trim().split('.');
  final List<int> numbers = <int>[];
  for (final String part in parts) {
    final int? number = int.tryParse(part);
    if (number == null || number < 0) return null;
    numbers.add(number);
  }
  return numbers;
}

/// Whether [store] is a later version than [installed]. The App Store listing
/// is two-part and the bundle three-part, so `1.6` and `1.6.0` are equal.
bool isNewerVersion(String store, String installed) {
  final List<int>? a = parseVersion(store);
  final List<int>? b = parseVersion(installed);
  if (a == null || b == null) return false;
  for (var i = 0; i < a.length || i < b.length; i++) {
    final int x = i < a.length ? a[i] : 0;
    final int y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// This app's version in a lookup answer, or null when it has none.
String? parseLookupVersion(String body) {
  final Object? json;
  try {
    json = jsonDecode(body);
  } on FormatException {
    return null;
  }
  if (json is! Map<String, Object?>) return null;
  final Object? results = json['results'];
  if (results is! List<Object?>) return null;
  for (final Object? result in results) {
    if (result is! Map<String, Object?>) continue;
    if (result['bundleId'] != appStoreBundleId) continue;
    final Object? version = result['version'];
    if (version is String && parseVersion(version) != null) return version;
  }
  return null;
}

/// The App Store's version, or null when it could not be learned. Never throws.
Future<String?> fetchStoreVersion({
  HttpRead read = readUrl,
  int? stamp,
  Duration timeout = lookupTimeout,
}) async {
  final int buster = stamp ?? DateTime.now().millisecondsSinceEpoch;
  try {
    for (final String storefront in lookupStorefronts) {
      final String body = await read(
        lookupUri(storefront, buster),
      ).timeout(timeout);
      final String? version = parseLookupVersion(body);
      if (version != null) return version;
    }
  } catch (_) {
    // Offline, slow or refused: the next check will ask again.
  }
  return null;
}

Future<String> readUrl(Uri url) async {
  final HttpClient client = HttpClient()..connectionTimeout = lookupTimeout;
  try {
    final HttpClientRequest request = await client.getUrl(url);
    final HttpClientResponse response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }
    return await response.transform(utf8.decoder).join();
  } finally {
    client.close(force: true);
  }
}
