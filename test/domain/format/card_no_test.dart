// The printed card number, pinned against the console's `lib/cards/card-no.ts`
// and the Postgres `parse_card_no` / `format_card_no` they mirror. The desk
// types "4", "04", "0004" and "NO. 0004" for the same card, and a client that
// disagrees about which of those is a number finds a different card (or none).
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';

void main() {
  group('formatCardNo', () {
    test('zero-pads to four digits', () {
      expect(formatCardNo(4), '0004');
      expect(formatCardNo(42), '0042');
      expect(formatCardNo(9999), '9999');
    });
  });

  group('cardLabel', () {
    test('is what is printed on the card', () {
      expect(cardLabel(4), 'NO. 0004');
    });

    test('an empty prefix gives the bare number', () {
      expect(cardLabel(4, prefix: ''), '0004');
      expect(cardLabel(4, prefix: '  '), '0004');
    });
  });

  group('parseCardNo', () {
    test('reads every way the desk writes a number', () {
      for (final String text in <String>[
        '4',
        '04',
        '0004',
        'NO. 0004',
        'no.4',
      ]) {
        expect(parseCardNo(text), 4, reason: text);
      }
    });

    test('is null for nothing, too many digits, or out of range', () {
      expect(parseCardNo(null), isNull);
      expect(parseCardNo(''), isNull);
      expect(parseCardNo('NO.'), isNull);
      expect(parseCardNo('12345'), isNull);
      expect(parseCardNo('0'), isNull);
      expect(parseCardNo('0000'), isNull);
    });

    test('1 and 9999 are the ends of the range', () {
      expect(parseCardNo('1'), 1);
      expect(parseCardNo('9999'), 9999);
    });
  });

  group('cardNoSearchClause', () {
    test('a short run of digits also finds the holder of that card', () {
      expect(cardNoSearchClause('4'), ',card_no.eq.4');
      expect(cardNoSearchClause('0004'), ',card_no.eq.4');
      expect(cardNoSearchClause(' no. 4 '), ',card_no.eq.4');
    });

    test('anything that is not a card number adds nothing', () {
      expect(cardNoSearchClause('Anjali'), '');
      expect(cardNoSearchClause('98012345'), '');
      expect(cardNoSearchClause('12345'), '');
      expect(cardNoSearchClause('0'), '');
      expect(cardNoSearchClause(''), '');
    });
  });
}
