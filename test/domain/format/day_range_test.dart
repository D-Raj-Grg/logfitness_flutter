// Calendar-day arithmetic on date-only values (UTC midnight), the Dart side of
// the console's `addDays` / `daysBetween` in `lib/format.ts`. The point of all
// of it is that a day is a day: no offset and no daylight saving may move it.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';

void main() {
  group('addDays', () {
    test('steps back across a month and a year boundary', () {
      expect(addDays(DateTime.utc(2026, 3, 2), -6), DateTime.utc(2026, 2, 24));
      expect(addDays(DateTime.utc(2026, 1, 3), -6), DateTime.utc(2025, 12, 28));
    });

    test('steps forward over a leap day', () {
      expect(addDays(DateTime.utc(2028, 2, 28), 2), DateTime.utc(2028, 3, 1));
    });

    test('reads the calendar day off a local value, not its instant', () {
      expect(addDays(DateTime(2026, 12, 10), 1), DateTime.utc(2026, 12, 11));
    });
  });

  group('daysBetween', () {
    test('counts whole calendar days', () {
      expect(
        daysBetween(DateTime.utc(2026, 12, 4), DateTime.utc(2026, 12, 10)),
        6,
      );
      expect(
        daysBetween(DateTime.utc(2026, 12, 10), DateTime.utc(2026, 12, 10)),
        0,
      );
    });

    test('is negative when the end is before the start', () {
      expect(
        daysBetween(DateTime.utc(2026, 12, 10), DateTime.utc(2026, 12, 9)),
        -1,
      );
    });

    test('is exact across a month with a clock change somewhere else', () {
      expect(
        daysBetween(DateTime.utc(2026, 3, 1), DateTime.utc(2026, 4, 1)),
        31,
      );
    });
  });
}
