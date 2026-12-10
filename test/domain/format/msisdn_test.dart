// `normaliseMsisdn` is the Dart twin of `normaliseMsisdn` in
// `logfitness_saas/lib/phone/format.ts` and of `public.normalise_msisdn`. These
// are the same spellings the console's own tests treat as one number, because
// the visitor log's "Matches member" hint is only as good as this comparison.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/format/msisdn.dart';

void main() {
  group('normaliseMsisdn', () {
    test('every spelling of one number comes out equal', () {
      for (final spelling in <String>[
        '9812345678',
        '98123 45678',
        '981-234-5678',
        '+977 9812345678',
        '+977-9812345678',
        '009779812345678',
        '977 9812345678',
      ]) {
        expect(normaliseMsisdn(spelling), '9812345678', reason: spelling);
      }
    });

    test('anything that is not a Nepali mobile is null, never a guess', () {
      expect(normaliseMsisdn(null), isNull);
      expect(normaliseMsisdn(''), isNull);
      expect(normaliseMsisdn('abc'), isNull);
      // A landline, a short code, a mobile one digit short, a foreign number.
      expect(normaliseMsisdn('01-4123456'), isNull);
      expect(normaliseMsisdn('16001'), isNull);
      expect(normaliseMsisdn('981234567'), isNull);
      expect(normaliseMsisdn('+91 98765 43210'), isNull);
    });

    test('977 is only a country code when more than ten digits remain', () {
      // A ten-digit number cannot start with 977 and be a mobile here: the
      // first digit must be 9 and the whole thing ten long, so "9771234567"
      // is a mobile, not "771234567" behind a country code.
      expect(normaliseMsisdn('9771234567'), '9771234567');
    });
  });
}
