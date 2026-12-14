import 'package:flutter_test/flutter_test.dart';

import 'package:logfitness_flutter/data/dashboard/dashboard_models.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

DashboardToday _today(String date, List<(int, int?, int?)> month) =>
    DashboardToday.fromJson(<String, dynamic>{
      'today': date,
      'month': <Map<String, dynamic>>[
        for (final (int day, int? now, int? last) in month)
          <String, dynamic>{'day': day, 'this_paisa': now, 'last_paisa': last},
      ],
    });

String _money(int paisa) => '$paisa';

ReportsOverview _overview(List<String> ends, {int? count}) =>
    ReportsOverview.fromJson(<String, dynamic>{
      'today': '2026-12-28',
      'expiring': <String, dynamic>{
        'count': count ?? ends.length,
        'value_paisa': 0,
        'rows': <Map<String, dynamic>>[
          for (final String end in ends)
            <String, dynamic>{
              'id': end,
              'full_name': 'A',
              'end_date': end,
              'value_paisa': 150000,
            },
        ],
      },
      'dues': <String, dynamic>{'count': 2, 'value_paisa': 5000},
      'movement': <Map<String, dynamic>>[
        <String, dynamic>{'month': '2026-11-01', 'new_members': 9, 'lost': 9},
        <String, dynamic>{'month': '2026-12-01', 'new_members': 3, 'lost': 1},
      ],
    });

void main() {
  group('expiring in 7 days', () {
    test('includes the 7th day across a year end, not the 8th', () {
      final Expiring e = _overview(<String>[
        '2026-12-28',
        '2027-01-04',
        '2027-01-05',
      ]).expiringWithin(7);

      expect(e.count, 2);
      expect(e.valuePaisa, 300000);
      expect(e.truncated, isFalse);
    });

    test('past the row cap the larger count wins, never for a trainer', () {
      final ReportsOverview o = _overview(<String>['2026-12-29'], count: 120);
      const SnapshotRow totals = SnapshotRow(expiring7d: 104);

      expect(o.expiringWithin(7).truncated, isTrue);
      expect(expiringCount(totals: totals, overview: o, compact: false), 104);
      expect(expiringCount(totals: totals, overview: o, compact: true), 104);
      expect(
        expiringCount(totals: totals, overview: null, compact: false),
        104,
      );
    });

    test('this month of the movement rows, and the dues', () {
      final ReportsOverview o = _overview(const <String>[]);

      expect((o.newThisMonth, o.lostThisMonth), (3, 1));
      expect((o.duesCount, o.duesPaisa), (2, 5000));
    });
  });

  group('money this month', () {
    test('against the same day last month, rounded as the console does', () {
      expect(
        _today('2026-12-02', <(int, int?, int?)>[
          (1, 100, 150),
          (2, 199, 200),
          (3, null, 900),
        ]).monthSummary(_money),
        // -0.5% rounds to 0, as Math.round has it.
        '199 so far, level with the same day last month.',
      );
      expect(
        _today('2026-12-01', <(int, int?, int?)>[
          (1, 150, 100),
        ]).monthSummary(_money),
        '150 so far, up 50% on the same day last month.',
      );
    });

    test('a shorter last month stands in with its final total', () {
      final DashboardToday d = _today('2027-03-30', <(int, int?, int?)>[
        (28, 10, 400),
        (29, 20, null),
        (30, 200, null),
      ]);

      expect(
        d.monthSummary(_money),
        '200 so far, down 50% on the whole of last month.',
      );
      expect(d.monthSoFarPaisa, 200);
    });

    test('no percentage of nothing, and an empty month is empty', () {
      expect(
        _today('2026-12-01', <(int, int?, int?)>[
          (1, 5, 0),
          (2, null, 70),
        ]).monthSummary(_money),
        '5 so far, against 0 by the same day last month.',
      );
      expect(
        _today('2026-12-01', <(int, int?, int?)>[(1, 0, 0)]).monthIsEmpty,
        isTrue,
      );
    });
  });

  test('hours run from the first busy one to the last with no gaps', () {
    final DashboardToday d = DashboardToday.fromJson(<String, dynamic>{
      'today': '2026-12-11',
      'hours': <Map<String, dynamic>>[
        <String, dynamic>{'hour': 3, 'today': 0, 'usual': null},
        <String, dynamic>{'hour': 6, 'today': 2, 'usual': 1.5},
        <String, dynamic>{'hour': 9, 'today': 0, 'usual': 0.2},
      ],
    });

    expect(d.hourPoints.map((HourPoint p) => p.hour), <int>[6, 7, 8, 9]);
    expect(
      <String>[hourLabel(0), hourLabel(12), hourLabel(18)],
      <String>['12am', '12pm', '6pm'],
    );
    // The database's date, whatever the phone's clock says.
    expect(weekdayName(d.today), 'Friday');
  });

  test('a sale folds in the money taken with it, not a later instalment', () {
    final DateTime at = DateTime.utc(2026, 12, 11, 4);
    RecentPayment payment(
      String id,
      Duration after, {
      PaymentKind kind = PaymentKind.payment,
      int paisa = 1000,
    }) => RecentPayment(
      id: id,
      memberId: 'm',
      membershipId: 's',
      amountPaisa: paisa,
      method: PaymentMethod.cash,
      kind: kind,
      paidAt: at.add(after),
    );

    final List<ActivityEntry> rows = mergeActivity(
      <RecentPayment>[
        payment('with', const Duration(seconds: 5)),
        payment('later', const Duration(minutes: 1)),
        payment(
          'back',
          const Duration(hours: 1),
          kind: PaymentKind.refund,
          paisa: -400,
        ),
      ],
      <RecentSale>[
        RecentSale(
          id: 's',
          memberId: 'm',
          planName: 'Monthly',
          pricePaisa: 3000,
          createdAt: at,
          memberName: '  ',
        ),
      ],
    );

    expect(rows.map((ActivityEntry r) => r.note), <String>[
      'refund',
      'payment',
      'paid',
    ]);
    expect((rows.first.amountPaisa, rows.first.moneyOut), (400, true));
    expect(rows.last.name, 'Removed member');
  });

  test('the totals row is the one without a branch', () {
    const Snapshot s = Snapshot(<SnapshotRow>[
      SnapshotRow(activeMembers: 5),
      SnapshotRow(branchId: 'b', activeMembers: 5),
    ]);

    expect(s.totals!.activeMembers, 5);
    expect(s.branches.single.branchId, 'b');
  });
}
