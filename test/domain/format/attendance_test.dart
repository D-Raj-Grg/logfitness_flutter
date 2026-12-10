import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/format/attendance.dart';

void main() {
  group('formatMinutesIn', () {
    test('under an hour is minutes', () {
      expect(formatMinutesIn(0), '0 min');
      expect(formatMinutesIn(1), '1 min');
      expect(formatMinutesIn(45), '45 min');
      expect(formatMinutesIn(59), '59 min');
    });

    test('whole hours drop the minutes', () {
      expect(formatMinutesIn(60), '1 hr');
      expect(formatMinutesIn(120), '2 hr');
    });

    test('hours and minutes say both', () {
      expect(formatMinutesIn(75), '1 hr 15 min');
      expect(formatMinutesIn(185), '3 hr 5 min');
    });

    test('rounds to the nearest whole minute, as the console does', () {
      expect(formatMinutesIn(44.6), '45 min');
      expect(formatMinutesIn(44.4), '44 min');
      // 59.6 is 60 once rounded: an hour, not "60 min".
      expect(formatMinutesIn(59.6), '1 hr');
    });

    test('never goes negative', () {
      // A check-out stamped a moment before its check-in (two clocks).
      expect(formatMinutesIn(-3), '0 min');
      expect(formatMinutesIn(-0.4), '0 min');
    });
  });
}
