// The figures derived from the report rows. Dart port of the console's
// `components/reports/*-summary.tsx`, `*-insights.tsx` and
// `overview/contact-lists.ts`; the definitions and wording are theirs.
import 'package:intl/intl.dart';

import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';

/// One ranked bar: the number is always written beside it.
typedef BarItem = ({String label, num value, String display, String? hint});

/// A headline figure.
typedef Stat = ({String label, String value, String? hint});

/// JavaScript's `Math.round`: halves go up, also below zero.
int jsRound(num value) => (value + 0.5).floor();

/// A number as the console prints it: no trailing ".0".
String plainNumber(num value) =>
    value == value.roundToDouble() ? '${value.round()}' : '$value';

/// One decimal, dropped when it is zero.
String oneDecimal(num value) {
  final String text = value.toStringAsFixed(1);
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

String capitalise(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

int _sum<T>(Iterable<T> rows, int Function(T) of) =>
    rows.fold(0, (int total, T row) => total + of(row));

/// Biggest first, ties in the order they arrived.
List<T> _ranked<T>(Iterable<T> items, int Function(T a, T b) compare) {
  final List<(int, T)> indexed = <(int, T)>[
    for (final (int i, T item) in items.indexed) (i, item),
  ];
  indexed.sort((a, b) {
    final int by = compare(a.$2, b.$2);
    return by != 0 ? by : a.$1.compareTo(b.$1);
  });
  return <T>[for (final (_, T item) in indexed) item];
}

// --- Revenue ---------------------------------------------------------------

typedef RevenueTotals = ({
  int gross,
  int refunds,
  int reversals,
  int net,
  int txns,
});

RevenueTotals revenueTotals(List<RevenueRow> rows) => (
  gross: _sum(rows, (RevenueRow r) => r.grossPaisa),
  refunds: _sum(rows, (RevenueRow r) => r.refundsPaisa),
  reversals: _sum(rows, (RevenueRow r) => r.reversalsPaisa),
  net: _sum(rows, (RevenueRow r) => r.netPaisa),
  txns: _sum(rows, (RevenueRow r) => r.txnCount),
);

class RevenueSummary {
  /// [period] ends no later than today (`ReportPeriod.upTo`). [previousNet] is
  /// the net of the same number of days just before it.
  factory RevenueSummary(
    List<RevenueRow> rows, {
    required int previousNet,
    required ReportPeriod period,
  }) {
    final int days = spanDays(period.from, period.to);
    final RevenueTotals totals = revenueTotals(rows);
    final int net = totals.net;

    final String before = days == 1
        ? 'the day before'
        : 'the $days days before';
    final int? change = previousNet > 0
        ? jsRound((net - previousNet) / previousNet * 100)
        : null;
    final String comparison = switch (change) {
      null => 'Nothing to compare in $before',
      0 => 'Level with $before',
      _ => '${change > 0 ? 'Up' : 'Down'} ${change.abs()}% on $before',
    };

    List<BarItem> netBy(String Function(RevenueRow) key) {
      final Map<String, int> by = <String, int>{};
      for (final RevenueRow row in rows) {
        by[key(row)] = (by[key(row)] ?? 0) + row.netPaisa;
      }
      return <BarItem>[
        for (final MapEntry<String, int> e in _ranked(
          by.entries,
          (a, b) => b.value.compareTo(a.value),
        ))
          (
            label: e.key,
            value: e.value,
            display: formatMoney(e.value),
            hint: net > 0 && e.value > 0
                ? '${jsRound(100 * e.value / net)}%'
                : null,
          ),
      ];
    }

    final List<BarItem> methods = netBy((r) => capitalise(r.method));
    final BarItem? top = methods.firstOrNull;
    final ReportGroup group = chartGrouping(
      period.groupBy,
      period.from,
      period.to,
      45,
    );
    final Map<DateTime, int> byBucket = <DateTime, int>{};
    for (final RevenueRow row in rows) {
      final DateTime bucket = bucketOf(row.period, group);
      byBucket[bucket] = (byBucket[bucket] ?? 0) + row.netPaisa;
    }

    return RevenueSummary._(
      stats: <Stat>[
        (label: 'Net collected', value: formatMoney(net), hint: comparison),
        (
          label: 'Average per day',
          // Whole rupees, as the console shows it.
          value: formatMoney(jsRound(net / days / 100) * 100),
          hint:
              '${plural(totals.txns, 'transaction')} over '
              '${plural(days, 'day')}',
        ),
        (
          label: 'Refunds and reversals',
          value: formatMoney(totals.refunds + totals.reversals),
          hint:
              'Refunds ${formatMoney(totals.refunds)}, '
              'reversals ${formatMoney(totals.reversals)}',
        ),
        (
          label: 'Top payment method',
          value: top != null && top.value > 0 ? top.label : '—',
          hint: top?.hint == null ? null : '${top!.hint} of net',
        ),
      ],
      group: group,
      points: <({DateTime period, int paisa})>[
        for (final DateTime bucket in bucketsBetween(
          period.from,
          period.to,
          group,
        ))
          (period: bucket, paisa: byBucket[bucket] ?? 0),
      ],
      methods: methods,
      branches: netBy((r) => r.branchName),
    );
  }

  const RevenueSummary._({
    required this.stats,
    required this.group,
    required this.points,
    required this.methods,
    required this.branches,
  });

  final List<Stat> stats;
  final ReportGroup group;
  final List<({DateTime period, int paisa})> points;
  final List<BarItem> methods;
  final List<BarItem> branches;
}

// --- Membership movement ---------------------------------------------------

class MovementSummary {
  factory MovementSummary(List<MovementRow> rows, ReportPeriod period) {
    final int fresh = _sum(rows, (MovementRow r) => r.newMembers);
    final int renewals = _sum(rows, (MovementRow r) => r.renewals);
    final int ended = _sum(rows, (MovementRow r) => r.expiries);
    final int lost = _sum(rows, (MovementRow r) => r.churned);
    final int change = fresh - lost;

    // Daily joins and losses are single digits: past a fortnight, by week.
    final ReportGroup group = chartGrouping(
      period.groupBy,
      period.from,
      period.to,
      14,
    );
    final Map<DateTime, (int, int)> byBucket = <DateTime, (int, int)>{};
    for (final MovementRow row in rows) {
      final DateTime bucket = bucketOf(row.period, group);
      final (int joined, int gone) = byBucket[bucket] ?? (0, 0);
      byBucket[bucket] = (
        joined + row.newMembers + row.renewals,
        gone + row.churned,
      );
    }

    return MovementSummary._(
      stats: <Stat>[
        (
          label: 'Joined',
          value: '${fresh + renewals}',
          hint: '$fresh new, ${plural(renewals, 'renewal')}',
        ),
        (
          label: 'Lost',
          value: '$lost',
          hint: 'Ended with nothing bought since',
        ),
        (
          label: 'New minus lost',
          value: change > 0 ? '+$change' : '$change',
          hint: change > 0
              ? 'The gym grew'
              : change < 0
              ? 'The gym shrank'
              : 'No change',
        ),
        (
          label: 'Came back',
          value: ended == 0 ? '—' : '${jsRound(100 * (ended - lost) / ended)}%',
          hint: ended == 0
              ? 'No memberships ended'
              : '${ended - lost} of $ended ended memberships were followed '
                    'by another',
        ),
      ],
      group: group,
      points: <({DateTime period, int joined, int lost})>[
        for (final DateTime bucket in bucketsBetween(
          period.from,
          period.to,
          group,
        ))
          (
            period: bucket,
            joined: byBucket[bucket]?.$1 ?? 0,
            lost: byBucket[bucket]?.$2 ?? 0,
          ),
      ],
    );
  }

  const MovementSummary._({
    required this.stats,
    required this.group,
    required this.points,
  });

  final List<Stat> stats;
  final ReportGroup group;
  final List<({DateTime period, int joined, int lost})> points;
}

// --- Attendance ------------------------------------------------------------

const List<String> weekdayNames = <String>[
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

class AttendanceSummary {
  factory AttendanceSummary(
    List<Visit> visits, {
    required DateTime from,
    required DateTime to,
    required DateTime today,
  }) {
    final Set<String> members = <String>{};
    final Map<DateTime, int> byDate = <DateTime, int>{};
    final List<int> byWeekday = List<int>.filled(7, 0);
    final Map<(int, int), int> cells = <(int, int), int>{};

    for (final Visit visit in visits) {
      members.add(visit.memberId);
      byDate[visit.attendedOn] = (byDate[visit.attendedOn] ?? 0) + 1;
      // 0 = Sunday. `attendedOn` is already the gym's calendar day.
      final int dow = visit.attendedOn.weekday % 7;
      byWeekday[dow] += 1;
      // The hour on the gym's clock, not the phone's.
      final int hour = orgWallClock(visit.checkedInAt).hour;
      cells[(dow, hour)] = (cells[(dow, hour)] ?? 0) + 1;
    }

    // How many of each weekday the period has had so far: a day still to come
    // is not a quiet day.
    final DateTime last = to.isBefore(today) ? to : today;
    final List<int> occurrences = List<int>.filled(7, 0);
    int days = 0;
    for (DateTime day = from; !day.isAfter(last); day = addDays(day, 1)) {
      occurrences[day.weekday % 7] += 1;
      days += 1;
    }

    MapEntry<DateTime, int>? busiest;
    for (final MapEntry<DateTime, int> entry in byDate.entries) {
      if (busiest == null || entry.value > busiest.value) busiest = entry;
    }

    final int total = visits.length;
    return AttendanceSummary._(
      stats: <Stat>[
        (label: 'Visits', value: '$total', hint: 'check-ins in this period'),
        (
          label: 'Members who came',
          value: '${members.length}',
          hint:
              '${oneDecimal(total / (members.isEmpty ? 1 : members.length))} '
              'visits each on average',
        ),
        (
          label: 'Visits a day',
          value: oneDecimal(total / (byDate.isEmpty ? 1 : byDate.length)),
          hint: 'over the ${byDate.length} of $days days with check-ins',
        ),
        (
          label: 'Busiest day',
          value: busiest == null ? '--' : formatPlainDate(busiest.key),
          hint: busiest == null ? null : '${busiest.value} check-ins',
        ),
      ],
      // Under a week there is at most one of each weekday, so an "average"
      // would only be the list below drawn again.
      weekdays: days < 7
          ? null
          : <BarItem>[
              for (int dow = 0; dow < 7; dow++)
                () {
                  final double average = occurrences[dow] == 0
                      ? 0
                      : byWeekday[dow] / occurrences[dow];
                  return (
                    label: weekdayNames[dow],
                    value: average,
                    display: oneDecimal(average),
                    hint: null,
                  );
                }(),
            ],
      cells: <HeatCell>[
        for (final MapEntry<(int, int), int> e in cells.entries)
          (dow: e.key.$1, hour: e.key.$2, visits: e.value),
      ],
    );
  }

  const AttendanceSummary._({
    required this.stats,
    required this.weekdays,
    required this.cells,
  });

  final List<Stat> stats;
  final List<BarItem>? weekdays;
  final List<HeatCell> cells;
}

/// Check-ins and members per period across the whole scope, oldest first.
List<({DateTime period, int checkIns, int members})> trendPoints(
  List<AttendanceTrendRow> rows,
) {
  final Map<DateTime, (int, int)> by = <DateTime, (int, int)>{};
  for (final AttendanceTrendRow row in rows) {
    final (int checkIns, int members) = by[row.period] ?? (0, 0);
    by[row.period] = (checkIns + row.checkIns, members + row.distinctMembers);
  }
  return <({DateTime period, int checkIns, int members})>[
    for (final DateTime period in by.keys.toList()..sort())
      (period: period, checkIns: by[period]!.$1, members: by[period]!.$2),
  ];
}

// --- Plan mix --------------------------------------------------------------

class PlanBranch {
  PlanBranch(this.name, this.rows)
    : totalActive = _sum(rows, (PlanMixRow r) => r.activeMemberships);

  final String name;
  final List<PlanMixRow> rows;
  final int totalActive;

  /// This plan's share of its own branch's active memberships.
  String share(PlanMixRow row) => totalActive == 0
      ? '—'
      : '${(row.activeMemberships / totalActive * 100).toStringAsFixed(1)}%';
}

List<PlanBranch> planBranches(List<PlanMixRow> rows) {
  final Map<String, List<PlanMixRow>> by = <String, List<PlanMixRow>>{};
  for (final PlanMixRow row in rows) {
    (by[row.branchId] ??= <PlanMixRow>[]).add(row);
  }
  return _ranked(<PlanBranch>[
    for (final List<PlanMixRow> group in by.values)
      PlanBranch(group.first.branchName, group),
  ], (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

class PlanSummary {
  /// Whole-scope totals: the same plan sold at two branches is one bar.
  factory PlanSummary(List<PlanMixRow> rows) {
    final Map<String, ({String name, int active, int value})> byPlan =
        <String, ({String name, int active, int value})>{};
    for (final PlanMixRow row in rows) {
      final plan = byPlan[row.planId];
      byPlan[row.planId] = (
        name: plan?.name ?? row.planName,
        active: (plan?.active ?? 0) + row.activeMemberships,
        value: (plan?.value ?? 0) + row.revenuePaisa,
      );
    }
    final List<String> ids = byPlan.keys.toList();
    final List<String> byActive = _ranked(ids, (a, b) {
      final int by = byPlan[b]!.active.compareTo(byPlan[a]!.active);
      return by != 0 ? by : byPlan[b]!.value.compareTo(byPlan[a]!.value);
    });
    final List<String> byValue = _ranked(ids, (a, b) {
      final int by = byPlan[b]!.value.compareTo(byPlan[a]!.value);
      return by != 0 ? by : byPlan[b]!.active.compareTo(byPlan[a]!.active);
    });
    final int active = _sum(byPlan.values, (p) => p.active);
    final int value = _sum(byPlan.values, (p) => p.value);

    String share(int part, int whole) =>
        whole > 0 ? '${jsRound(100 * part / whole)}%' : '0%';

    final popular = byPlan[byActive.firstOrNull];
    final earner = byPlan[byValue.firstOrNull];
    final List<String> small = <String>[
      for (final plan in byPlan.values)
        if (active > 0 && plan.active / active < 0.05) plan.name,
    ];

    return PlanSummary._(
      stats: <Stat>[
        (
          label: 'Active memberships',
          value: '$active',
          hint: 'Across ${plural(ids.length, 'plan')}',
        ),
        (
          label: 'Value after discount',
          value: formatMoney(value),
          hint: 'Of memberships active now',
        ),
        (
          label: 'Average per membership',
          value: formatMoney(
            active > 0 ? jsRound(value / active / 100) * 100 : 0,
          ),
          hint: 'After discount, all durations',
        ),
        (
          label: 'Most popular plan',
          value: popular?.name ?? '—',
          hint: popular == null
              ? null
              : '${share(popular.active, active)} of active memberships',
        ),
      ],
      byActive: <BarItem>[
        for (final String id in byActive)
          (
            label: byPlan[id]!.name,
            value: byPlan[id]!.active,
            display: '${byPlan[id]!.active}',
            hint: share(byPlan[id]!.active, active),
          ),
      ],
      byValue: <BarItem>[
        for (final String id in byValue)
          (
            label: byPlan[id]!.name,
            value: byPlan[id]!.value,
            display: formatMoney(byPlan[id]!.value),
            hint: share(byPlan[id]!.value, value),
          ),
      ],
      advice: <String>[
        if (ids.length > 1)
          byActive.first == byValue.first
              ? '${popular!.name} leads on both members '
                    '(${share(popular.active, active)}) and value '
                    '(${share(popular.value, value)}). Check its price first: '
                    'a change there moves the most money.'
              : '${popular!.name} has the most members, but ${earner!.name} '
                    'carries the most value. Offer ${earner.name} when '
                    '${popular.name} members renew.',
        if (small.isNotEmpty && ids.length > 2)
          'Under 5% of members each: ${small.join(', ')}. Consider promoting, '
              'merging or retiring them.',
      ],
    );
  }

  const PlanSummary._({
    required this.stats,
    required this.byActive,
    required this.byValue,
    required this.advice,
  });

  final List<Stat> stats;
  final List<BarItem> byActive;
  final List<BarItem> byValue;
  final List<String> advice;
}

// --- Absent members --------------------------------------------------------

const List<String> absenceBands = <String>[
  '14-29 days',
  '30-59 days',
  '60+ days',
];

const List<int> absentMinDaysOptions = <int>[14, 30, 60, 90];

/// The same week the dashboard and the member badge call "expiring".
const int expiringDays = 7;

bool _expiringSoon(AbsentRow row) =>
    row.daysToExpiry != null &&
    row.daysToExpiry! >= 0 &&
    row.daysToExpiry! <= expiringDays;

class AbsentSummary {
  /// Counts the whole set, before any band filter.
  factory AbsentSummary(List<AbsentRow> rows) {
    final List<AbsentRow> owing = <AbsentRow>[
      for (final AbsentRow r in rows)
        if (r.duePaisa > 0) r,
    ];
    return AbsentSummary._(
      total: rows.length,
      neverVisited: rows.where((AbsentRow r) => !r.everVisited).length,
      bands: <BarItem>[
        for (final String band in absenceBands)
          () {
            final List<AbsentRow> inBand = <AbsentRow>[
              for (final AbsentRow r in rows)
                if (r.band == band) r,
            ];
            final int due = _sum(inBand, (AbsentRow r) => r.duePaisa);
            final int soon = inBand.where(_expiringSoon).length;
            final String hint = <String>[
              if (due > 0) '${formatMoney(due)} owed',
              if (soon > 0) '$soon expiring',
            ].join(' · ');
            return (
              label: band,
              value: inBand.length,
              display: plural(inBand.length, 'member'),
              hint: hint.isEmpty ? null : hint,
            );
          }(),
      ],
      duePaisa: _sum(owing, (AbsentRow r) => r.duePaisa),
      owing: owing.length,
      expiring: rows.where(_expiringSoon).length,
    );
  }

  const AbsentSummary._({
    required this.total,
    required this.neverVisited,
    required this.bands,
    required this.duePaisa,
    required this.owing,
    required this.expiring,
  });

  final int total;
  final int neverVisited;
  final List<BarItem> bands;
  final int duePaisa;
  final int owing;
  final int expiring;
}

// --- Trainer utilization ---------------------------------------------------

/// The list is per trainer and branch; the bars compare people.
({List<BarItem> hours, List<BarItem> fill}) trainerBars(List<TrainerRow> rows) {
  final Map<String, List<TrainerRow>> by = <String, List<TrainerRow>>{};
  for (final TrainerRow row in rows) {
    (by[row.trainerId] ??= <TrainerRow>[]).add(row);
  }
  String round(num value) => plainNumber(jsRound(value * 10) / 10);
  int bigger(BarItem a, BarItem b) => b.value.compareTo(a.value);

  final List<BarItem> hours = <BarItem>[];
  final List<BarItem> fill = <BarItem>[];
  for (final List<TrainerRow> mine in by.values) {
    final num classHours = mine.fold<num>(0, (t, r) => t + r.classHours);
    final num ptHours = mine.fold<num>(0, (t, r) => t + r.ptHours);
    final int filled = _sum(mine, (TrainerRow r) => r.seatsFilled);
    final int seats = _sum(mine, (TrainerRow r) => r.seatsAvailable);
    final String name = mine.first.trainerName;
    hours.add((
      label: name,
      value: classHours + ptHours,
      display: '${round(classHours + ptHours)} h',
      hint: '${round(classHours)} class · ${round(ptHours)} PT',
    ));
    if (seats > 0) {
      fill.add((
        label: name,
        value: 100 * filled / seats,
        display: '${jsRound(100 * filled / seats)}%',
        hint: '$filled of $seats seats',
      ));
    }
  }
  return (hours: _ranked(hours, bigger), fill: _ranked(fill, bigger));
}

// --- Overview --------------------------------------------------------------

/// What the "collected this month" tile says against last month.
String monthChange(int current, int previous) {
  final int difference = current - previous;
  final String words = difference == 0
      ? 'Same as'
      : '${difference > 0 ? 'Up' : 'Down'} '
            '${previous > 0 ? '${jsRound(100 * difference.abs() / previous)}%' : formatMoney(difference.abs())} on';
  return '$words the same days last month (${formatMoney(previous)})';
}

String monthName(DateTime month, {bool long = false}) => DateFormat(
  long ? 'MMMM yyyy' : 'MMM',
  'en_US',
).format(DateTime(month.year, month.month));

/// Walked in, followed up, joined -- empty when nobody walked in.
({List<BarItem> bars, String description}) walkinFunnel(
  Map<String, int> walkins,
) {
  final int total = walkins.values.fold(0, (int a, int b) => a + b);
  if (total == 0) {
    return (bars: const <BarItem>[], description: 'Last 90 days.');
  }
  final int joined = walkins['converted'] ?? 0;
  final int followedUp = total - (walkins['new'] ?? 0);
  String share(int n) => '${jsRound(100 * n / total)}%';
  return (
    bars: <BarItem>[
      (label: 'Walked in', value: total, display: '$total', hint: null),
      (
        label: 'Followed up',
        value: followedUp,
        display: '$followedUp',
        hint: share(followedUp),
      ),
      (label: 'Joined', value: joined, display: '$joined', hint: share(joined)),
    ],
    description:
        'Last 90 days: $joined of $total joined (${share(joined)}), '
        'matched by phone.',
  );
}

enum ContactKind { expiring, lapsed, quiet, enquiries, joiners }

typedef ContactRow = ({String id, String name, String? phone, String detail});

class ContactList {
  const ContactList({
    required this.kind,
    required this.title,
    required this.count,
    required this.stake,
    required this.action,
    required this.empty,
    required this.rows,
  });

  final ContactKind kind;
  final String title;
  final int count;

  /// What is at stake, in a few words.
  final String stake;

  /// What to do with the people on the list.
  final String action;
  final String empty;
  final List<ContactRow> rows;
}

/// The five "contact today" lists. [canVisitors] is `visitors.view`: without
/// it the walk-ins are counted but nobody is named.
List<ContactList> contactLists(
  ReportsOverview data, {
  required bool canVisitors,
}) {
  String noCard(ContactPerson p) => p.hasCard ? '' : ' · no card';
  ContactRow row(ContactPerson p, String detail) =>
      (id: p.id, name: p.fullName, phone: p.phone, detail: detail);

  return <ContactList>[
    ContactList(
      kind: ContactKind.expiring,
      title: 'Expiring in 14 days',
      count: data.expiring.count,
      stake: '${formatMoney(data.expiring.valuePaisa)} in renewals',
      action: 'Remind them to renew before the plan ends.',
      empty: 'No memberships end in the next 14 days.',
      rows: <ContactRow>[
        for (final ContactPerson p in data.expiring.rows)
          () {
            final int days = daysBetween(data.today, p.endDate!);
            final String when = days == 0
                ? 'today'
                : 'in ${plural(days, 'day')}';
            return row(
              p,
              'Ends ${formatPlainDate(p.endDate!)} ($when) · ${p.planName}'
              ' · ${formatMoney(p.valuePaisa)}',
            );
          }(),
      ],
    ),
    ContactList(
      kind: ContactKind.lapsed,
      title: 'Lapsed in last 30 days',
      count: data.lapsed.count,
      stake: '${formatMoney(data.lapsed.valuePaisa)} to win back',
      action: 'Call and invite them back while the habit is fresh.',
      empty: 'Nobody has lapsed in the last 30 days.',
      rows: <ContactRow>[
        for (final ContactPerson p in data.lapsed.rows)
          row(
            p,
            'Ended ${formatPlainDate(p.endDate!)} · ${p.planName}'
            ' · ${formatMoney(p.valuePaisa)}',
          ),
      ],
    ),
    ContactList(
      kind: ContactKind.quiet,
      title: 'Not seen 14+ days',
      count: data.quiet.count,
      stake: 'Active, but may not renew',
      action: 'Ask how they are and when they are coming next.',
      empty: 'Every active member has been in during the last 14 days.',
      rows: <ContactRow>[
        for (final ContactPerson p in data.quiet.rows)
          row(
            p,
            (p.lastSeenOn != null
                    ? 'Last seen ${formatPlainDate(p.lastSeenOn!)} · '
                          '${plural(p.daysAbsent, 'day')} ago'
                    : 'No check-in on record · '
                          '${plural(p.daysAbsent, 'day')}') +
                noCard(p),
          ),
      ],
    ),
    ContactList(
      kind: ContactKind.enquiries,
      title: 'Walk-ins to follow up',
      count: data.enquiries.count,
      stake: 'Possible new members',
      action: 'Visited in the last 30 days and still marked new.',
      empty: canVisitors
          ? 'No walk-ins are waiting for a follow-up.'
          : 'Your role cannot see visitor details.',
      rows: <ContactRow>[
        if (canVisitors)
          for (final ContactPerson p in data.enquiries.rows)
            row(p, 'Visited ${formatPlainDate(p.visitedOn!)}'),
      ],
    ),
    ContactList(
      kind: ContactKind.joiners,
      title: 'New members rarely coming',
      count: data.joiners.count,
      stake: 'Of ${data.joiners.total} who joined in 12 weeks',
      action: 'Coming less than once a week. Help them start a routine.',
      empty: 'No recent joiner is coming less than once a week.',
      rows: <ContactRow>[
        for (final ContactPerson p in data.joiners.rows)
          row(
            p,
            'Joined ${formatPlainDate(p.joinedOn!)} · '
            '${plural(p.visits, 'visit')} in ${plural(p.daysIn, 'day')}'
            '${noCard(p)}',
          ),
      ],
    ),
  ];
}
