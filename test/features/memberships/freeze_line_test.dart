// The sentence the profile gives for a membership's freeze, and the arithmetic
// behind a booking. The five strings are the console's `freezeLine()`
// (`member-action-panel.tsx`) -- a desk reading the phone and a manager
// reading the console are told the same reason a Freeze is not on offer.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/memberships/membership.dart';
import 'package:logfitness_flutter/data/memberships/membership_freeze.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/memberships/freeze_line.dart';

Membership _membership({
  MembershipStatus status = MembershipStatus.active,
  int freezeDays = 15,
  int frozenDays = 0,
  DateTime? frozenOn,
  DateTime? frozenUntil,
}) => Membership(
  id: 'ms-1',
  orgId: 'org-1',
  branchId: 'branch-1',
  memberId: 'member-1',
  planId: 'plan-1',
  planName: 'Half-yearly',
  planType: PlanType.time,
  startDate: DateTime.utc(2026, 9, 1),
  endDate: DateTime.utc(2027, 3, 1),
  pricePaisa: 900000,
  discountPaisa: 0,
  signupFeePaisa: 0,
  status: status,
  frozenOn: frozenOn,
  frozenUntil: frozenUntil,
  frozenDays: frozenDays,
  freezeDays: freezeDays,
  createdAt: DateTime.utc(2026, 9, 1),
  updatedAt: DateTime.utc(2026, 9, 1),
);

MembershipFreeze _freezeRow({
  String membershipId = 'ms-1',
  int? days,
  DateTime? resumedOn,
  DateTime? plannedUntil,
}) => MembershipFreeze(
  id: 'f-1',
  membershipId: membershipId,
  frozenOn: DateTime.utc(2026, 12, 2),
  plannedUntil: plannedUntil,
  resumedOn: resumedOn,
  days: days,
  createdAt: DateTime.utc(2026, 12, 2),
);

void main() {
  group('freezeLine', () {
    test('Turned off wins over everything else', () {
      expect(
        freezeLine(
          orgEnabled: false,
          // Even a plan with no freeze days and a used freeze: the gym's
          // switch is the most general reason.
          m: _membership(freezeDays: 0),
          available: 0,
          used: const FreezeUsed(days: 7),
        ),
        'Turned off',
      );
    });

    test('Not on this plan when the plan carries no freeze days', () {
      expect(
        freezeLine(
          orgEnabled: true,
          m: _membership(freezeDays: 0),
          available: 0,
        ),
        'Not on this plan',
      );
    });

    test('Used: N days, <date> once the one freeze has been taken', () {
      expect(
        freezeLine(
          orgEnabled: true,
          m: _membership(),
          available: 0,
          used: FreezeUsed(days: 7, frozenOn: DateTime.utc(2026, 12, 2)),
        ),
        'Used: 7 days, 02 Dec 2026',
      );
    });

    test('a freeze from before the history table has days but no date', () {
      expect(
        freezeLine(
          orgEnabled: true,
          m: _membership(),
          available: 0,
          used: const FreezeUsed(days: 1),
        ),
        'Used: 1 day',
      );
    });

    test('plain Used when it is used but the details are not to hand', () {
      expect(
        freezeLine(orgEnabled: true, m: _membership(), available: 0),
        'Used',
      );
    });

    test('never says days are available when the server says none are', () {
      // The plan carries 30 days, but the server's `freeze_available` is 0
      // (a freeze already taken, say): the disabled tile must read "Used",
      // not "7 days available".
      expect(
        freezeLine(
          orgEnabled: true,
          m: _membership(freezeDays: 30),
          available: 0,
        ),
        'Used',
      );
    });

    test('N days, once it starts for a membership that has not begun', () {
      expect(
        freezeLine(
          orgEnabled: true,
          m: _membership(status: MembershipStatus.upcoming, freezeDays: 30),
          available: 7,
        ),
        // One freeze is never longer than 7 days, whatever the plan carries.
        '7 days, once it starts',
      );
    });

    test('N days available for an active membership', () {
      expect(
        freezeLine(
          orgEnabled: true,
          m: _membership(freezeDays: 30),
          available: 7,
        ),
        '7 days available',
      );
      expect(
        freezeLine(
          orgEnabled: true,
          m: _membership(freezeDays: 3),
          available: 3,
        ),
        '3 days available',
      );
      expect(
        freezeLine(
          orgEnabled: true,
          m: _membership(freezeDays: 1),
          available: 1,
        ),
        '1 day available',
      );
    });
  });

  group('freeze length and resume date', () {
    test('a freeze is min(7, plan freeze days) long', () {
      expect(freezeLength(_membership(freezeDays: 0)), 0);
      expect(freezeLength(_membership(freezeDays: 4)), 4);
      expect(freezeLength(_membership(freezeDays: 7)), 7);
      expect(freezeLength(_membership(freezeDays: 30)), 7);
    });

    test('the resume date is the gym\'s today plus the length', () {
      expect(
        freezeResumeDate(today: DateTime.utc(2026, 12, 28), days: 7),
        // Across a month and a year boundary: calendar days, not 24h blocks.
        DateTime.utc(2027, 1, 4),
      );
    });
  });

  group('freezeUsedFor', () {
    test('reads the history row that credited days', () {
      final FreezeUsed? used = freezeUsedFor(_membership(), <MembershipFreeze>[
        _freezeRow(days: 6, resumedOn: DateTime.utc(2026, 12, 8)),
      ]);
      expect(used?.days, 6);
      expect(used?.frozenOn, DateTime.utc(2026, 12, 2));
    });

    test('a running freeze and a 0-day mistake are not "used"', () {
      expect(
        freezeUsedFor(_membership(), <MembershipFreeze>[
          _freezeRow(days: null),
          _freezeRow(days: 0, resumedOn: DateTime.utc(2026, 12, 2)),
        ]),
        isNull,
      );
    });

    test('another membership\'s freeze is not this one\'s', () {
      expect(
        freezeUsedFor(_membership(), <MembershipFreeze>[
          _freezeRow(
            membershipId: 'ms-0',
            days: 7,
            resumedOn: DateTime.utc(2026, 12, 9),
          ),
        ]),
        isNull,
      );
    });

    test('falls back to frozen_days for freezes before the history', () {
      final FreezeUsed? used = freezeUsedFor(
        _membership(frozenDays: 5),
        const <MembershipFreeze>[],
      );
      expect(used?.days, 5);
      expect(used?.frozenOn, isNull);
    });

    test('nothing used, nothing to say', () {
      expect(freezeUsedFor(_membership(), const <MembershipFreeze>[]), isNull);
      expect(freezeUsedFor(null, const <MembershipFreeze>[]), isNull);
    });
  });

  group('frozenDaysLine', () {
    final DateTime today = DateTime.utc(2026, 12, 5);

    test('a booked freeze says how long and how much is left', () {
      expect(
        frozenDaysLine(
          _membership(
            status: MembershipStatus.frozen,
            frozenOn: DateTime.utc(2026, 12, 2),
            frozenUntil: DateTime.utc(2026, 12, 9),
          ),
          today,
        ),
        'Frozen 7 days, 4 left',
      );
    });

    test('days left never goes negative if the sweep is late', () {
      expect(
        frozenDaysLine(
          _membership(
            status: MembershipStatus.frozen,
            frozenOn: DateTime.utc(2026, 11, 20),
            frozenUntil: DateTime.utc(2026, 11, 27),
          ),
          today,
        ),
        'Frozen 7 days, 0 left',
      );
    });

    test('an old open-ended freeze only knows how long it has run', () {
      expect(
        frozenDaysLine(
          _membership(
            status: MembershipStatus.frozen,
            frozenOn: DateTime.utc(2026, 12, 2),
          ),
          today,
        ),
        'Frozen 3 days',
      );
    });
  });

  group('freezeRowsDays', () {
    final DateTime today = DateTime.utc(2026, 12, 5);

    test('a closed row counts what it credited, a running one what elapsed', () {
      expect(
        freezeRowsDays(<MembershipFreeze>[
          _freezeRow(resumedOn: DateTime.utc(2026, 11, 9), days: 7),
          // Frozen 2 Dec, today 5 Dec: 3 days so far, whatever it is booked for.
          _freezeRow(plannedUntil: DateTime.utc(2026, 12, 9)),
        ], today),
        10,
      );
    });

    test('no rows is 0', () {
      expect(freezeRowsDays(const <MembershipFreeze>[], today), 0);
    });
  });

  group('frozenDaysTotal', () {
    final DateTime today = DateTime.utc(2026, 12, 5);

    test('is what the memberships have credited, from every freeze', () {
      expect(
        frozenDaysTotal(<Membership>[
          _membership(frozenDays: 7),
          _membership(frozenDays: 5),
        ], today),
        12,
      );
    });

    test('adds what a running freeze has paused so far', () {
      expect(
        frozenDaysTotal(<Membership>[
          _membership(frozenDays: 7),
          _membership(
            status: MembershipStatus.frozen,
            frozenOn: DateTime.utc(2026, 12, 2),
            frozenUntil: DateTime.utc(2026, 12, 9),
          ),
        ], today),
        // 7 credited + 3 elapsed of the running freeze.
        10,
      );
    });

    test('a member never frozen is 0', () {
      expect(frozenDaysTotal(const <Membership>[], today), 0);
      expect(frozenDaysTotal(<Membership>[_membership()], today), 0);
    });
  });
}
