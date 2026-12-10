// What `dailyCollection` puts on the wire, pinned without a network: the
// repository's own round trip cannot be faked (see
// `members_repository_test.dart`), so the decision about *which* arguments to
// send lives in a pure function and is tested here.
//
// The parity target is `logfitness_saas/lib/db/payments.ts`
// `dailyCollection`, and the migration behind it,
// `20261103100000_daily_collection_date_range.sql`: `p_to` omitted means the
// single day `p_on`, and both omitted means the org's own today.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/payments/payments_repository.dart';

void main() {
  group('dailyCollectionParams', () {
    test('a range sends both ends as wire dates', () {
      expect(
        dailyCollectionParams(
          on: DateTime.utc(2026, 12, 4),
          to: DateTime.utc(2026, 12, 10),
        ),
        <String, dynamic>{'p_on': '2026-12-04', 'p_to': '2026-12-10'},
      );
    });

    test('a date is sent as the day it names, whatever the device offset', () {
      // A local midnight is another day in UTC east of Greenwich; the wire
      // form must read the picked day, not the instant.
      expect(
        dailyCollectionParams(
          on: DateTime.utc(2026, 1, 1),
          to: DateTime.utc(2026, 1, 1),
        ),
        <String, dynamic>{'p_on': '2026-01-01', 'p_to': '2026-01-01'},
      );
    });

    test('a single day omits p_to, which the function reads as that day', () {
      expect(
        dailyCollectionParams(on: DateTime.utc(2026, 12, 4)),
        <String, dynamic>{'p_on': '2026-12-04'},
      );
    });

    test('no dates at all omits both, so the org decides what today is', () {
      expect(dailyCollectionParams(), isEmpty);
      expect(
        dailyCollectionParams(branchIds: <String>['b1']),
        <String, dynamic>{
          'p_branch_ids': <String>['b1'],
        },
      );
    });

    test('branch ids ride along beside the range', () {
      expect(
        dailyCollectionParams(
          on: DateTime.utc(2026, 12, 4),
          to: DateTime.utc(2026, 12, 10),
          branchIds: <String>['b1', 'b2'],
        ),
        <String, dynamic>{
          'p_on': '2026-12-04',
          'p_to': '2026-12-10',
          'p_branch_ids': <String>['b1', 'b2'],
        },
      );
    });
  });
}
