// The drawer's date window: what the From / To pickers and the quick-range
// chips do to it. Pure on purpose -- `today` is passed in, so the org's day
// (never the phone's) is what every chip is measured against, and the tests
// need no clock.
//
// Parity target: `PaymentsFilters` in the console's
// `components/payments/payments-filters.tsx`.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/features/payments/collection_range.dart';

void main() {
  final DateTime today = DateTime.utc(2026, 12, 10);

  group('quick ranges', () {
    test('Last 7 days is today-6 .. today, both ends inclusive', () {
      final CollectionRange range = CollectionRange.quick(
        CollectionQuickRange.last7,
        today,
      );
      expect(range.on, DateTime.utc(2026, 12, 4));
      expect(range.to, today);
    });

    test('Last 30 days is today-29 .. today', () {
      final CollectionRange range = CollectionRange.quick(
        CollectionQuickRange.last30,
        today,
      );
      expect(range.on, DateTime.utc(2026, 11, 11));
      expect(range.to, today);
    });

    test('Today leaves the day to the database, which knows the org', () {
      final CollectionRange range = CollectionRange.quick(
        CollectionQuickRange.today,
        today,
      );
      expect(range.on, isNull);
      expect(range.to, isNull);
    });

    test('the chip that matches the window reads as selected', () {
      final CollectionRange last7 = CollectionRange.quick(
        CollectionQuickRange.last7,
        today,
      );
      expect(last7.isQuick(CollectionQuickRange.last7, today), isTrue);
      expect(last7.isQuick(CollectionQuickRange.last30, today), isFalse);
      expect(last7.isQuick(CollectionQuickRange.today, today), isFalse);

      const CollectionRange untouched = CollectionRange();
      expect(untouched.isQuick(CollectionQuickRange.today, today), isTrue);
    });

    test('today picked by hand is still the Today chip', () {
      final CollectionRange range = CollectionRange(on: today);
      expect(range.isQuick(CollectionQuickRange.today, today), isTrue);
    });

    test('a window that was Last 7 yesterday is not Last 7 now', () {
      final CollectionRange stale = CollectionRange.quick(
        CollectionQuickRange.last7,
        DateTime.utc(2026, 12, 9),
      );
      expect(stale.isQuick(CollectionQuickRange.last7, today), isFalse);
    });
  });

  group('picking an end', () {
    test('From alone is a single day', () {
      final CollectionRange range = const CollectionRange().withFrom(
        DateTime.utc(2026, 12, 1),
        today,
      );
      expect(range.on, DateTime.utc(2026, 12, 1));
      expect(range.to, isNull);
    });

    test('From keeps a later To', () {
      final CollectionRange range = CollectionRange(
        on: DateTime.utc(2026, 12, 4),
        to: today,
      ).withFrom(DateTime.utc(2026, 12, 1), today);
      expect(range.on, DateTime.utc(2026, 12, 1));
      expect(range.to, today);
    });

    test('From past To drags To along rather than showing nothing', () {
      final CollectionRange range = CollectionRange(
        on: DateTime.utc(2026, 12, 1),
        to: DateTime.utc(2026, 12, 3),
      ).withFrom(DateTime.utc(2026, 12, 8), today);
      expect(range.on, DateTime.utc(2026, 12, 8));
      expect(range.to, isNull);
    });

    test('To with no From starts the window at the org today', () {
      final CollectionRange range = const CollectionRange().withTo(
        DateTime.utc(2026, 12, 7),
        today,
      );
      // A backwards range is a typo, not a question: the earlier day leads.
      expect(range.on, DateTime.utc(2026, 12, 7));
      expect(range.to, today);
    });

    test('To on the From day collapses back to a single day', () {
      final CollectionRange range = CollectionRange(
        on: DateTime.utc(2026, 12, 4),
        to: today,
      ).withTo(DateTime.utc(2026, 12, 4), today);
      expect(range.on, DateTime.utc(2026, 12, 4));
      expect(range.to, isNull);
    });
  });

  group('describing the window', () {
    test('Today, one day, or a span', () {
      expect(const CollectionRange().title, 'Today');
      expect(
        CollectionRange(on: DateTime.utc(2026, 12, 4)).title,
        '04 Dec 2026',
      );
      expect(
        CollectionRange(
          on: DateTime.utc(2026, 12, 4),
          to: DateTime.utc(2026, 12, 10),
        ).title,
        '04 Dec 2026 – 10 Dec 2026',
      );
    });

    test('a span is said to be one only when it spans days', () {
      expect(const CollectionRange().isSpan, isFalse);
      expect(CollectionRange(on: today).isSpan, isFalse);
      expect(CollectionRange(on: today, to: today).isSpan, isFalse);
      expect(
        CollectionRange(on: DateTime.utc(2026, 12, 9), to: today).isSpan,
        isTrue,
      );
    });
  });
}
