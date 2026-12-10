// What the dashboard RPCs answer with, and the sums the console does on top of
// them (`components/dashboard/**`, `reports/overview/contact-lists.ts`).
//
// "Today" is always the `today` the database sent, resolved in the gym's own
// timezone. Nothing here reads the phone's clock.
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';

typedef Json = Map<String, dynamic>;

int _int(Object? value) => (value as num?)?.toInt() ?? 0;

DateTime _day(Object value) => DateTime.parse('${value}T00:00:00Z');

List<T> _list<T>(Object? rows, T Function(Json row) of) => <T>[
  for (final Object? row in (rows as List<dynamic>?) ?? const <dynamic>[])
    of(Map<String, dynamic>.from(row! as Map<dynamic, dynamic>)),
];

Json _map(Object? value) =>
    Map<String, dynamic>.from((value as Map<dynamic, dynamic>?) ?? const {});

/// One `org_snapshot` row. [branchId] is null on the totals row.
class SnapshotRow {
  const SnapshotRow({
    this.branchId,
    this.branchName,
    this.activeMembers = 0,
    this.collectedTodayPaisa = 0,
    this.checkInsToday = 0,
    this.expiring7d = 0,
    this.duesPaisa = 0,
  });

  factory SnapshotRow.fromJson(Json json) => SnapshotRow(
    branchId: json['branch_id'] as String?,
    branchName: json['branch_name'] as String?,
    activeMembers: _int(json['active_members']),
    collectedTodayPaisa: _int(json['collected_today_paisa']),
    checkInsToday: _int(json['check_ins_today']),
    expiring7d: _int(json['expiring_7d']),
    duesPaisa: _int(json['dues_paisa']),
  );

  final String? branchId;
  final String? branchName;
  final int activeMembers;
  final int collectedTodayPaisa;
  final int checkInsToday;
  final int expiring7d;
  final int duesPaisa;
}

class Snapshot {
  const Snapshot(this.rows);

  final List<SnapshotRow> rows;

  SnapshotRow? get totals {
    for (final SnapshotRow row in rows) {
      if (row.branchId == null) return row;
    }
    return null;
  }

  List<SnapshotRow> get branches => <SnapshotRow>[
    for (final SnapshotRow row in rows)
      if (row.branchId != null) row,
  ];
}

typedef HourRow = ({int hour, int today, double usual});
typedef MonthDay = ({int day, int? thisPaisa, int? lastPaisa});
typedef HourPoint = ({int hour, int today, double usual});

/// `dashboard_today`.
class DashboardToday {
  const DashboardToday({
    required this.today,
    this.checkIns = 0,
    this.usualByNow,
    this.usualDay,
    this.hours = const <HourRow>[],
    this.month = const <MonthDay>[],
  });

  factory DashboardToday.fromJson(Json json) => DashboardToday(
    today: _day(json['today'] as String),
    checkIns: _int(json['check_ins']),
    usualByNow: (json['usual_by_now'] as num?)?.toInt(),
    usualDay: (json['usual_day'] as num?)?.toInt(),
    hours: _list(
      json['hours'],
      (Json h) => (
        hour: _int(h['hour']),
        today: _int(h['today']),
        usual: (h['usual'] as num?)?.toDouble() ?? 0,
      ),
    ),
    month: _list(
      json['month'],
      (Json d) => (
        day: _int(d['day']),
        thisPaisa: (d['this_paisa'] as num?)?.toInt(),
        lastPaisa: (d['last_paisa'] as num?)?.toInt(),
      ),
    ),
  );

  final DateTime today;
  final int checkIns;
  final int? usualByNow;
  final int? usualDay;
  final List<HourRow> hours;
  final List<MonthDay> month;

  /// The running total as of the last day that has happened.
  int get monthSoFarPaisa {
    for (final MonthDay point in month.reversed) {
      if (point.thisPaisa != null) return point.thisPaisa!;
    }
    return 0;
  }

  /// Whether last month holds money worth drawing a line for.
  bool get comparesMonth => month.any((MonthDay d) => (d.lastPaisa ?? 0) != 0);

  bool get monthIsEmpty =>
      !comparesMonth && !month.any((MonthDay d) => (d.thisPaisa ?? 0) != 0);

  /// This month against last month on the same day. [money] formats paisa.
  String monthSummary(String Function(int paisa) money) {
    int current = 0;
    for (final MonthDay point in month) {
      if (point.day == today.day) current = point.thisPaisa ?? 0;
    }
    final String soFar = '${money(current)} so far';
    if (!comparesMonth) {
      return '$soFar. No money recorded last month to compare.';
    }
    // A shorter last month has no such day, so its final total stands in.
    MonthDay? previous;
    for (final MonthDay point in month) {
      if (point.day <= today.day && point.lastPaisa != null) previous = point;
    }
    final int last = previous?.lastPaisa ?? 0;
    final String when = previous?.day == today.day
        ? 'the same day last month'
        : 'the whole of last month';
    // A percentage of nothing (or of a net refund) means nothing.
    if (last <= 0) return '$soFar, against ${money(last)} by $when.';
    // JavaScript's Math.round (half goes up), so both screens say one number.
    final int percent = ((current - last) / last * 100 + 0.5).floor();
    if (percent == 0) return '$soFar, level with $when.';
    return '$soFar, ${percent > 0 ? 'up' : 'down'} ${percent.abs()}% on $when.';
  }

  /// From the first hour with anything in it to the last, with no gaps.
  List<HourPoint> get hourPoints {
    final Map<int, HourRow> byHour = <int, HourRow>{
      for (final HourRow row in hours)
        if (row.today > 0 || row.usual > 0) row.hour: row,
    };
    if (byHour.isEmpty) return const <HourPoint>[];
    final int first = byHour.keys.reduce((int a, int b) => a < b ? a : b);
    final int last = byHour.keys.reduce((int a, int b) => a > b ? a : b);
    return <HourPoint>[
      for (int h = first; h <= last; h++)
        (hour: h, today: byHour[h]?.today ?? 0, usual: byHour[h]?.usual ?? 0),
    ];
  }
}

String hourLabel(int hour) =>
    '${hour % 12 == 0 ? 12 : hour % 12}${hour < 12 ? 'am' : 'pm'}';

const List<String> _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// The weekday of a date-only value.
String weekdayName(DateTime day) => _weekdays[day.weekday - 1];

/// A person on one of `reports_overview`'s lists.
class OverviewPerson {
  const OverviewPerson({
    required this.id,
    required this.fullName,
    this.phone,
    this.endDate,
    this.planName,
    this.valuePaisa = 0,
    this.lastSeenOn,
    this.daysAbsent = 0,
    this.hasCard = true,
    this.visitedOn,
  });

  factory OverviewPerson.fromJson(Json json) {
    DateTime? day(String key) =>
        json[key] == null ? null : _day(json[key] as String);
    return OverviewPerson(
      id: json['id'] as String,
      fullName: json['full_name'] as String? ?? '',
      phone: json['phone'] as String?,
      endDate: day('end_date'),
      planName: json['plan_name'] as String?,
      valuePaisa: _int(json['value_paisa']),
      lastSeenOn: day('last_seen_on'),
      daysAbsent: _int(json['days_absent']),
      hasCard: json['has_card'] as bool? ?? true,
      visitedOn: day('visited_on'),
    );
  }

  final String id;
  final String fullName;
  final String? phone;
  final DateTime? endDate;
  final String? planName;
  final int valuePaisa;
  final DateTime? lastSeenOn;
  final int daysAbsent;
  final bool hasCard;
  final DateTime? visitedOn;
}

typedef PeopleList = ({int count, int valuePaisa, List<OverviewPerson> rows});

PeopleList _people(Object? value) {
  final Json json = _map(value);
  return (
    count: _int(json['count']),
    valuePaisa: _int(json['value_paisa']),
    rows: _list(json['rows'], OverviewPerson.fromJson),
  );
}

typedef Expiring = ({
  int count,
  int valuePaisa,
  List<OverviewPerson> rows,
  bool truncated,
});

/// The parts of `reports_overview` the dashboard shows.
class ReportsOverview {
  const ReportsOverview({
    required this.today,
    this.expiring = const (count: 0, valuePaisa: 0, rows: <OverviewPerson>[]),
    this.quiet = const (count: 0, valuePaisa: 0, rows: <OverviewPerson>[]),
    this.enquiries = const (count: 0, valuePaisa: 0, rows: <OverviewPerson>[]),
    this.duesCount = 0,
    this.duesPaisa = 0,
    this.newThisMonth = 0,
    this.lostThisMonth = 0,
  });

  factory ReportsOverview.fromJson(Json json) {
    final String today = json['today'] as String;
    final Json dues = _map(json['dues']);
    final List<Json> movement = _list(json['movement'], (Json m) => m);
    final Json month = movement.firstWhere(
      (Json m) => (m['month'] as String).startsWith(today.substring(0, 7)),
      orElse: () => <String, dynamic>{},
    );
    return ReportsOverview(
      today: _day(today),
      expiring: _people(json['expiring']),
      quiet: _people(json['quiet']),
      enquiries: _people(json['enquiries']),
      duesCount: _int(dues['count']),
      duesPaisa: _int(dues['value_paisa']),
      newThisMonth: _int(month['new_members']),
      lostThisMonth: _int(month['lost']),
    );
  }

  final DateTime today;

  /// The next 14 days.
  final PeopleList expiring;
  final PeopleList quiet;
  final PeopleList enquiries;
  final int duesCount;
  final int duesPaisa;
  final int newThisMonth;
  final int lostThisMonth;

  /// The part of the 14-day list ending within [days]. The rows are ordered
  /// and capped, so [Expiring.truncated] means count and value are minimums.
  Expiring expiringWithin(int days) {
    final DateTime cutoff = addDays(today, days);
    final List<OverviewPerson> rows = <OverviewPerson>[
      for (final OverviewPerson row in expiring.rows)
        if (row.endDate != null && !row.endDate!.isAfter(cutoff)) row,
    ];
    return (
      rows: rows,
      count: rows.length,
      valuePaisa: rows.fold(0, (int s, OverviewPerson r) => s + r.valuePaisa),
      truncated:
          rows.length == expiring.rows.length && expiring.count > rows.length,
    );
  }
}

/// The "Expiring in 7 days" figure: counted from the same rows as its money
/// and the "Do today" list. Past the row cap, for a trainer, and while the
/// overview is missing, the snapshot's count.
int expiringCount({
  required SnapshotRow totals,
  required ReportsOverview? overview,
  required bool compact,
}) {
  if (compact || overview == null) return totals.expiring7d;
  final Expiring expiring = overview.expiringWithin(7);
  if (!expiring.truncated) return expiring.count;
  return expiring.count > totals.expiring7d
      ? expiring.count
      : totals.expiring7d;
}

class RecentPayment {
  const RecentPayment({
    required this.id,
    required this.memberId,
    required this.amountPaisa,
    required this.method,
    required this.kind,
    required this.paidAt,
    this.membershipId,
    this.memberName,
  });

  factory RecentPayment.fromJson(Json json) => RecentPayment(
    id: json['id'] as String,
    memberId: json['member_id'] as String,
    membershipId: json['membership_id'] as String?,
    amountPaisa: _int(json['amount_paisa']),
    method: PaymentMethod.fromDb(json['method'] as String),
    kind: PaymentKind.fromDb(json['kind'] as String),
    paidAt: DateTime.parse(json['paid_at'] as String),
    memberName: _map(json['member'])['full_name'] as String?,
  );

  final String id;
  final String memberId;
  final String? membershipId;
  final int amountPaisa;
  final PaymentMethod method;
  final PaymentKind kind;
  final DateTime paidAt;
  final String? memberName;
}

class RecentSale {
  const RecentSale({
    required this.id,
    required this.memberId,
    required this.planName,
    required this.pricePaisa,
    required this.createdAt,
    this.discountPaisa = 0,
    this.renewal = false,
    this.memberName,
  });

  factory RecentSale.fromJson(Json json) => RecentSale(
    id: json['id'] as String,
    memberId: json['member_id'] as String,
    planName: json['plan_name'] as String? ?? '',
    pricePaisa: _int(json['price_paisa']),
    discountPaisa: _int(json['discount_paisa']),
    renewal: json['previous_membership_id'] != null,
    createdAt: DateTime.parse(json['created_at'] as String),
    memberName: _map(json['member'])['full_name'] as String?,
  );

  final String id;
  final String memberId;
  final String planName;
  final int pricePaisa;
  final int discountPaisa;
  final bool renewal;
  final DateTime createdAt;
  final String? memberName;
}

/// One line of "Latest activity": a sale (with the money taken with it, when
/// there was any) or a payment on its own.
class ActivityEntry {
  const ActivityEntry({
    required this.memberId,
    required this.name,
    required this.at,
    required this.amountPaisa,
    required this.note,
    this.sale,
    this.method,
    this.moneyOut = false,
  });

  final String memberId;
  final String name;
  final DateTime at;

  /// Never negative: [moneyOut] carries the sign.
  final int amountPaisa;
  final String note;

  /// "New · Monthly" or "Renewed · Monthly" for a sale.
  final String? sale;
  final PaymentMethod? method;
  final bool moneyOut;
}

const int kActivityRows = 8;

String _name(String? value) =>
    (value?.trim().isNotEmpty ?? false) ? value!.trim() : 'Removed member';

/// Payments and memberships sold in one list, newest first. A sale and the
/// money taken with it are written in one transaction, so a payment within a
/// minute of its sale folds into it; a later instalment does not.
List<ActivityEntry> mergeActivity(
  List<RecentPayment> payments,
  List<RecentSale> sales,
) {
  final Set<String> merged = <String>{};
  final List<ActivityEntry> rows = <ActivityEntry>[];
  for (final RecentSale sale in sales) {
    RecentPayment? paid;
    for (final RecentPayment p in payments) {
      if (p.kind == PaymentKind.payment &&
          p.membershipId == sale.id &&
          p.paidAt.difference(sale.createdAt).inMilliseconds.abs() < 60000) {
        paid = p;
        break;
      }
    }
    if (paid != null) merged.add(paid.id);
    rows.add(
      ActivityEntry(
        memberId: sale.memberId,
        name: _name(sale.memberName),
        at: sale.createdAt,
        sale: '${sale.renewal ? 'Renewed' : 'New'} · ${sale.planName}',
        method: paid?.method,
        amountPaisa: paid?.amountPaisa ?? sale.pricePaisa - sale.discountPaisa,
        note: paid == null ? 'plan price' : 'paid',
      ),
    );
  }
  for (final RecentPayment p in payments) {
    if (merged.contains(p.id)) continue;
    rows.add(
      ActivityEntry(
        memberId: p.memberId,
        name: _name(p.memberName),
        at: p.paidAt,
        method: p.method,
        amountPaisa: p.amountPaisa.abs(),
        note: switch (p.kind) {
          PaymentKind.refund => 'refund',
          PaymentKind.reversal => 'never received',
          _ => 'payment',
        },
        moneyOut: p.kind != PaymentKind.payment,
      ),
    );
  }
  rows.sort((ActivityEntry a, ActivityEntry b) => b.at.compareTo(a.at));
  return rows.take(kActivityRows).toList(growable: false);
}
