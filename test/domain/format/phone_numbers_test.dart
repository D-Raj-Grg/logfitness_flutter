// How the Phone screen writes numbers, names and times.
//
// Twin of `logfitness_saas/lib/phone/format.ts`; the cases are the ones that
// file's callers depend on, with a fixed `now` so "Today" is not a clock.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';

void main() {
  group('normaliseMsisdn', () {
    test('writes the same number however it was typed', () {
      for (final String typed in <String>[
        '9812345678',
        '98123 45678',
        '+977 9812345678',
        '00977-9812345678',
        '977 9812345678',
      ]) {
        expect(normaliseMsisdn(typed), '9812345678', reason: typed);
      }
    });

    test('is null for anything that is not a Nepali mobile', () {
      expect(normaliseMsisdn(null), isNull);
      expect(normaliseMsisdn(''), isNull);
      expect(normaliseMsisdn('014412345'), isNull);
      expect(normaliseMsisdn('8812345678'), isNull);
      expect(normaliseMsisdn('981234567'), isNull);
    });
  });

  group('formatMsisdn', () {
    test('groups a Nepali mobile 4-3-3', () {
      expect(formatMsisdn('9841234567'), '9841-234-567');
    });

    test('leaves a short code or a sender name as it came', () {
      expect(formatMsisdn('NTC'), 'NTC');
      expect(formatMsisdn('IDNTCAlert'), 'IDNTCAlert');
    });

    test('says so when there is no number at all', () {
      expect(formatMsisdn(null), 'Unknown number');
      expect(formatMsisdn(''), 'Unknown number');
    });
  });

  group('nameInitials', () {
    test('first and last word, upper case', () {
      expect(nameInitials('anjali shrestha'), 'AS');
      expect(nameInitials('Anjali Devi Shrestha'), 'AS');
      expect(nameInitials('Anjali'), 'A');
    });

    test('a number gets a hash', () {
      expect(nameInitials(null), '#');
      expect(nameInitials('   '), '#');
    });
  });

  group('callDuration', () {
    final DateTime start = DateTime.utc(2026, 12, 9, 6);

    test('is null when the call never ended', () {
      expect(callDuration(start, null), isNull);
    });

    test('seconds, then minutes and seconds', () {
      expect(
        callDuration(start, start.add(const Duration(seconds: 12))),
        '12 s',
      );
      expect(
        callDuration(start, start.add(const Duration(seconds: 65))),
        '1 min 5 s',
      );
      expect(
        callDuration(start, start.add(const Duration(minutes: 3))),
        '3 min',
      );
    });

    test('never goes negative', () {
      expect(
        callDuration(start, start.subtract(const Duration(seconds: 5))),
        '0 s',
      );
    });
  });

  group('times in the gym day (Kathmandu, UTC+5:45)', () {
    // 2026-12-10 12:00 in Kathmandu.
    final DateTime now = DateTime.utc(2026, 12, 10, 6, 15);

    test(
      'the list shows a time today, a word yesterday, a weekday this week, a date after',
      () {
        expect(phoneListTime(DateTime.utc(2026, 12, 10, 3, 0), now), '08:45');
        expect(
          phoneListTime(DateTime.utc(2026, 12, 9, 3, 0), now),
          'Yesterday',
        );
        expect(phoneListTime(DateTime.utc(2026, 12, 6, 3, 0), now), 'Sun');
        expect(phoneListTime(DateTime.utc(2026, 11, 20, 3, 0), now), '20 Nov');
      },
    );

    test('a message just before Kathmandu midnight is still that day', () {
      // 18:10 UTC on the 9th is 23:55 Kathmandu on the 9th -> yesterday.
      expect(
        phoneListTime(DateTime.utc(2026, 12, 9, 18, 10), now),
        'Yesterday',
      );
      // 18:20 UTC is 00:05 Kathmandu on the 10th -> today.
      expect(phoneListTime(DateTime.utc(2026, 12, 9, 18, 20), now), '00:05');
    });

    test('the thread separates days with a label', () {
      expect(phoneDayLabel(DateTime.utc(2026, 12, 10, 3), now), 'Today');
      expect(phoneDayLabel(DateTime.utc(2026, 12, 9, 3), now), 'Yesterday');
      expect(
        phoneDayLabel(DateTime.utc(2026, 12, 4, 3), now),
        'Fri, 04 Dec 2026',
      );
    });

    test('two instants on one gym day share a key', () {
      expect(
        phoneDayKey(DateTime.utc(2026, 12, 9, 18, 10)),
        phoneDayKey(DateTime.utc(2026, 12, 9, 1)),
      );
      expect(
        phoneDayKey(DateTime.utc(2026, 12, 9, 18, 10)),
        isNot(phoneDayKey(DateTime.utc(2026, 12, 9, 18, 20))),
      );
    });
  });
}
