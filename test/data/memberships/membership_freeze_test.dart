// `membership_freezes`, as the console's `listFreezesForMember` selects it:
// the columns plus the plan name embedded from the membership.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/memberships/membership_freeze.dart';

Map<String, dynamic> _row(Map<String, dynamic> overrides) => <String, dynamic>{
  'id': '11111111-1111-4111-8111-111111111111',
  'membership_id': '22222222-2222-4222-8222-222222222222',
  'frozen_on': '2026-12-02',
  'planned_until': '2026-12-09',
  'resumed_on': null,
  'days': null,
  'ended_by': null,
  'notes': null,
  'created_at': '2026-12-02T04:15:00+00:00',
  'membership': <String, dynamic>{'plan_name': 'Half-yearly'},
  ...overrides,
};

void main() {
  final DateTime today = DateTime.utc(2026, 12, 5);

  group('MembershipFreeze.fromRow', () {
    test('maps a running freeze and lifts the plan name out of the embed', () {
      final MembershipFreeze freeze = MembershipFreeze.fromRow(
        _row(<String, dynamic>{}),
      );

      expect(freeze.planName, 'Half-yearly');
      // `date` columns, pinned to UTC midnight so no offset moves the day.
      expect(freeze.frozenOn, DateTime.utc(2026, 12, 2));
      expect(freeze.frozenOn.isUtc, isTrue);
      expect(freeze.plannedUntil, DateTime.utc(2026, 12, 9));
      expect(freeze.isOpen, isTrue);
      expect(freeze.days, isNull);
      expect(freeze.endedBy, isNull);
    });

    test('maps a finished freeze', () {
      final MembershipFreeze freeze = MembershipFreeze.fromRow(
        _row(<String, dynamic>{
          'resumed_on': '2026-12-09',
          'days': 7,
          'ended_by': 'auto',
          'notes': 'Travelling',
        }),
      );

      expect(freeze.isOpen, isFalse);
      expect(freeze.resumedOn, DateTime.utc(2026, 12, 9));
      expect(freeze.days, 7);
      expect(freeze.endedBy, 'auto');
      expect(freeze.notes, 'Travelling');
    });

    test('a value a newer backend adds to ended_by still decodes', () {
      final MembershipFreeze freeze = MembershipFreeze.fromRow(
        _row(<String, dynamic>{
          'resumed_on': '2026-12-09',
          'days': 7,
          'ended_by': 'something_new',
        }),
      );

      expect(freeze.endedBy, 'something_new');
    });

    test('an embed RLS or the join left empty is a null plan name', () {
      expect(
        MembershipFreeze.fromRow(_row(<String, dynamic>{'membership': null}))
            .planName,
        isNull,
      );
    });

    test('an old open-ended freeze has no planned_until', () {
      final MembershipFreeze freeze = MembershipFreeze.fromRow(
        _row(<String, dynamic>{'planned_until': null}),
      );

      expect(freeze.plannedUntil, isNull);
      expect(freeze.resumes, isNull);
    });
  });

  group('days, as the console counts them', () {
    test('a closed freeze counts what it credited', () {
      final MembershipFreeze freeze = MembershipFreeze.fromRow(
        _row(<String, dynamic>{
          'resumed_on': '2026-12-04',
          'days': 2,
          'ended_by': 'staff',
        }),
      );

      // Unfrozen early: 2 days credited, not the 7 that were booked.
      expect(freeze.daysAt(today), 2);
      expect(freeze.daysLeftAt(today), isNull);
      expect(freeze.resumes, DateTime.utc(2026, 12, 4));
    });

    test('a running booked freeze counts its booked length and days left', () {
      final MembershipFreeze freeze = MembershipFreeze.fromRow(
        _row(<String, dynamic>{}),
      );

      expect(freeze.daysAt(today), 7);
      expect(freeze.daysLeftAt(today), 4);
    });

    test('days left never goes negative if the sweep is late', () {
      final MembershipFreeze freeze = MembershipFreeze.fromRow(
        _row(<String, dynamic>{}),
      );

      expect(freeze.daysLeftAt(DateTime.utc(2026, 12, 12)), 0);
    });

    test('a running open-ended freeze counts only what has elapsed', () {
      final MembershipFreeze freeze = MembershipFreeze.fromRow(
        _row(<String, dynamic>{'planned_until': null}),
      );

      expect(freeze.daysAt(today), 3);
      expect(freeze.daysAt(DateTime.utc(2026, 12, 1)), 0);
      expect(freeze.daysLeftAt(today), isNull);
    });
  });
}
