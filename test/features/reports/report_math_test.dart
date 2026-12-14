// The derived figures and the CSV text, against the console's definitions.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/payments/payment_rpc_results.dart';
import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/features/payments/arrears_screen.dart';
import 'package:logfitness_flutter/features/reports/report_csv.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';

import 'report_fixtures.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

String stat(List<Stat> stats, String label) =>
    stats.firstWhere((Stat s) => s.label == label).value;

String? hint(List<Stat> stats, String label) =>
    stats.firstWhere((Stat s) => s.label == label).hint;

void main() {
  final ReportPeriod tenDays = ReportPeriod(
    preset: PeriodPreset.custom,
    from: d(2026, 12, 2),
    to: d(2026, 12, 11),
  );

  test('revenue: totals, comparison, average in whole rupees, shares', () {
    final List<RevenueRow> rows = <RevenueRow>[
      revenueRow('2026-12-02', 'cash', gross: 300000, refunds: 50000),
      revenueRow('2026-12-03', 'esewa', gross: 100555, reversals: 555),
    ];
    final RevenueSummary s = RevenueSummary(
      rows,
      previousNet: 280000,
      period: tenDays,
    );
    expect(stat(s.stats, 'Net collected'), 'NPR 3,500');
    expect(hint(s.stats, 'Net collected'), 'Up 25% on the 10 days before');
    expect(stat(s.stats, 'Average per day'), 'NPR 350');
    expect(hint(s.stats, 'Average per day'), '2 transactions over 10 days');
    expect(stat(s.stats, 'Refunds and reversals'), 'NPR 505.55');
    expect(stat(s.stats, 'Top payment method'), 'Cash');
    expect(hint(s.stats, 'Top payment method'), '71% of net');
    expect(s.points, hasLength(10));
    expect(s.points.first.paisa, 250000);
    expect(s.points.last.paisa, 0);
    expect(
      hint(
        RevenueSummary(rows, previousNet: 0, period: tenDays).stats,
        'Net collected',
      ),
      'Nothing to compare in the 10 days before',
    );
  });

  test('movement: joined, lost, net change and came back', () {
    final MovementSummary s = MovementSummary(<MovementRow>[
      movementRow('2026-12-02', fresh: 3, renewals: 2, expiries: 4, churned: 1),
      movementRow('2026-12-09', fresh: 1, churned: 2, expiries: 2),
    ], tenDays);
    expect(stat(s.stats, 'Joined'), '6');
    expect(hint(s.stats, 'Joined'), '4 new, 2 renewals');
    expect(stat(s.stats, 'Lost'), '3');
    expect(stat(s.stats, 'New minus lost'), '+1');
    expect(stat(s.stats, 'Came back'), '50%');
    expect(s.group, ReportGroup.day);
    expect(
      stat(MovementSummary(const <MovementRow>[], tenDays).stats, 'Came back'),
      '—',
    );
  });

  test('attendance: gym hour, weekday averages, days so far', () {
    final AttendanceSummary s = AttendanceSummary(
      <Visit>[
        // 00:20 UTC is 06:05 in Kathmandu. 07 Dec 2026 is a Monday.
        visit('a', '2026-12-07T00:20:00Z', '2026-12-07'),
        visit('b', '2026-12-07T00:30:00Z', '2026-12-07'),
        visit('a', '2026-12-08T12:00:00Z', '2026-12-08'),
      ],
      from: d(2026, 12, 2),
      to: d(2026, 12, 20),
      today: d(2026, 12, 11),
    );
    expect(stat(s.stats, 'Visits'), '3');
    expect(stat(s.stats, 'Members who came'), '2');
    expect(hint(s.stats, 'Members who came'), '1.5 visits each on average');
    expect(stat(s.stats, 'Visits a day'), '1.5');
    expect(
      hint(s.stats, 'Visits a day'),
      'over the 2 of 10 days with check-ins',
    );
    expect(stat(s.stats, 'Busiest day'), '07 Dec 2026');
    expect(s.cells.first, (dow: 1, hour: 6, visits: 2));
    // One Monday so far, though two fall in the range asked for.
    expect(s.weekdays![1].display, '2');
  });

  test('attendance trend sums branches per period, oldest first', () {
    expect(
      trendPoints(<AttendanceTrendRow>[
        trendRow('2026-12-08', 'b1', 5, 4),
        trendRow('2026-12-07', 'b1', 2, 2),
        trendRow('2026-12-08', 'b2', 1, 1),
      ]),
      <Object>[
        (period: d(2026, 12, 7), checkIns: 2, members: 2),
        (period: d(2026, 12, 8), checkIns: 6, members: 5),
      ],
    );
  });

  test('plan mix: share within the branch, one bar per plan', () {
    final List<PlanMixRow> rows = <PlanMixRow>[
      planRow('b1', 'Monthly', 'p1', active: 3, value: 300000),
      planRow('b1', 'Yearly', 'p2', active: 1, value: 1200000),
      planRow('b2', 'Monthly', 'p1', active: 4, value: 400000),
    ];
    final List<PlanBranch> branches = planBranches(rows);
    expect(branches.first.share(rows.first), '75.0%');
    final PlanSummary s = PlanSummary(rows);
    expect(stat(s.stats, 'Active memberships'), '8');
    expect(stat(s.stats, 'Average per membership'), 'NPR 2,375');
    expect(stat(s.stats, 'Most popular plan'), 'Monthly');
    expect(s.byValue.first.label, 'Yearly');
    expect(s.advice.single, contains('Offer Yearly when Monthly'));
    expect(plansCsv(rows)[1].last, '75.0%');
  });

  test('absent: dues, expiring within a week, never visited', () {
    final AbsentSummary s = AbsentSummary(<AbsentRow>[
      absentRow('14-29 days', due: 50000, toExpiry: 7),
      absentRow('60+ days', toExpiry: -1, visited: false),
      absentRow('60+ days', toExpiry: 8),
    ]);
    expect((s.total, s.neverVisited, s.owing, s.expiring), (3, 1, 1, 1));
    expect(s.bands.first.hint, 'NPR 500 owed · 1 expiring');
    expect(s.bands.last.display, '2 members');
  });

  test('trainers: hours and fill per person across branches', () {
    final bars = trainerBars(<TrainerRow>[
      trainerRow(
        't1',
        'Asha',
        classHours: 1.5,
        ptHours: 1,
        filled: 5,
        seats: 10,
      ),
      trainerRow('t1', 'Asha', classHours: 1, filled: 10, seats: 10),
      trainerRow('t2', 'Bina', ptHours: 5),
    ]);
    expect(bars.hours.map((b) => b.display), <String>['5 h', '3.5 h']);
    expect(bars.fill.single.display, '75%');
    expect(bars.fill.single.hint, '15 of 20 seats');
  });

  test('overview wording: month change and walk-in funnel', () {
    expect(
      monthChange(150000, 100000),
      'Up 50% on the same days last month (NPR 1,000)',
    );
    expect(monthChange(100, 0), 'Up NPR 1 on the same days last month (NPR 0)');
    final funnel = walkinFunnel(<String, int>{
      'converted': 2,
      'new': 5,
      'lost': 1,
    });
    expect(funnel.bars.map((b) => b.value), <num>[8, 3, 2]);
    expect(funnel.description, contains('2 of 8 joined (25%)'));
  });

  test('contact lists name nobody without visitors.view', () {
    final ReportsOverview data = ReportsOverview.fromJson(overviewJson());
    final List<ContactList> lists = contactLists(data, canVisitors: false);
    expect(lists, hasLength(5));
    expect(lists[0].rows.single.detail, contains('(in 3 days) · Monthly'));
    expect(lists[3].count, 1);
    expect(lists[3].rows, isEmpty);
  });

  test('arrears ageing shares are of everything owed', () {
    final List<BarItem> bars = arrearsAgeing(<ArrearsRow>[
      arrearsRow('0-30', 300),
      arrearsRow('90+', 100),
    ]);
    expect(bars.map((b) => b.hint), <String>['75%', '0%', '0%', '25%']);
  });

  test('CSV quotes, guards formulas and ends lines for Excel', () {
    expect(
      toCsv(<List<Object?>>[
        <Object?>['Name', 'Note'],
        <Object?>['=cmd', 'say "hi"'],
        <Object?>[null, -5],
      ]),
      '"Name","Note"\r\n"\'=cmd","say ""hi"""\r\n,"\'-5"',
    );
    expect(
      csvFileName(
        'revenue',
        oneBranch: false,
        from: d(2026, 12, 1),
        to: d(2026, 12, 11),
      ),
      'revenue-all-2026-12-01-to-2026-12-11.csv',
    );
    expect(
      csvUndatedFileName('plans', oneBranch: true, today: d(2026, 12, 11)),
      'plans-branch-2026-11-12-to-2026-12-11.csv',
    );
    expect(
      revenueCsv(<RevenueRow>[
        revenueRow('2026-12-02', 'cash', gross: 1234500),
      ])[1],
      <Object?>[
        '2026-12-02',
        'Main',
        'cash',
        'NPR 12,345',
        'NPR 0',
        'NPR 0',
        'NPR 12,345',
        1,
      ],
    );
  });
}
