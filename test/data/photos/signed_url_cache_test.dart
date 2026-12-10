import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/photos/member_photos_repository.dart';

void main() {
  test('a signed URL is reused until shortly before it expires', () {
    var now = DateTime.utc(2026, 1, 1);
    final cache = SignedUrlCache(now: () => now)..put('a', 'url-a', 3600);

    now = now.add(const Duration(minutes: 54));
    expect(cache['a'], 'url-a');
    expect(cache['b'], isNull);

    now = now.add(const Duration(minutes: 2));
    expect(cache['a'], isNull);
  });
}
