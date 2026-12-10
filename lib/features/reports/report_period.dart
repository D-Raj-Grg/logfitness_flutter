// The period a report covers. Dart port of the console's
// `lib/reports/period.ts` and `components/reports/revenue-movement-buckets.ts`.
//
// All values are date-only (UTC midnight); "today" is the gym's, handed in by
// the caller. Which day a payment or visit belongs to is decided in SQL.
import 'package:intl/intl.dart';

import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';

enum PeriodPreset {
  today('Today'),
  last7('Last 7 days'),
  last30('Last 30 days'),
  month('This month'),
  custom('Custom range');

  const PeriodPreset(this.label);
  final String label;
}

/// The names are what `report_period()` takes.
enum ReportGroup {
  day('Day'),
  week('Week'),
  month('Month');

  const ReportGroup(this.label);
  final String label;
}

class ReportPeriod {
  const ReportPeriod({
    required this.preset,
    required this.from,
    required this.to,
    this.groupBy = ReportGroup.day,
  });

  /// Defaults to the last 30 days by day. A backwards custom range is a typo,
  /// not a question, so it is swapped.
  factory ReportPeriod.resolve(
    DateTime today, {
    PeriodPreset preset = PeriodPreset.last30,
    ReportGroup groupBy = ReportGroup.day,
    DateTime? customFrom,
    DateTime? customTo,
  }) {
    DateTime from = switch (preset) {
      PeriodPreset.today => today,
      PeriodPreset.last7 => addDays(today, -6),
      PeriodPreset.last30 => addDays(today, -29),
      PeriodPreset.month => DateTime.utc(today.year, today.month),
      PeriodPreset.custom => customFrom ?? addDays(today, -30),
    };
    DateTime to = preset == PeriodPreset.custom ? customTo ?? today : today;
    if (from.isAfter(to)) (from, to) = (to, from);
    return ReportPeriod(preset: preset, from: from, to: to, groupBy: groupBy);
  }

  final PeriodPreset preset;
  final DateTime from;
  final DateTime to;
  final ReportGroup groupBy;

  /// "12 Nov 2026 – 11 Dec 2026", or one day.
  String get title => from == to
      ? formatPlainDate(from)
      : '${formatPlainDate(from)} – ${formatPlainDate(to)}';

  /// A "to" in the future must not add empty days to an average or a
  /// comparison.
  ReportPeriod upTo(DateTime today) => to.isAfter(today) && !from.isAfter(today)
      ? ReportPeriod(preset: preset, from: from, to: today, groupBy: groupBy)
      : this;

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod &&
      other.preset == preset &&
      other.from == from &&
      other.to == to &&
      other.groupBy == groupBy;

  @override
  int get hashCode => Object.hash(preset, from, to, groupBy);
}

/// Days in `from .. to`, both ends counted.
int spanDays(DateTime from, DateTime to) => daysBetween(from, to) + 1;

/// The coarser of what was asked for and what the range can legibly show.
/// [maxDaily] is the longest range still drawn day by day.
ReportGroup chartGrouping(
  ReportGroup asked,
  DateTime from,
  DateTime to,
  int maxDaily,
) {
  final int days = spanDays(from, to);
  final ReportGroup fits = days > 200
      ? ReportGroup.month
      : days > maxDaily
      ? ReportGroup.week
      : ReportGroup.day;
  return asked.index > fits.index ? asked : fits;
}

/// The same bucket start as `report_period()` in SQL: ISO Monday, or the 1st.
DateTime bucketOf(DateTime day, ReportGroup group) => switch (group) {
  ReportGroup.day => day,
  ReportGroup.week => addDays(day, 1 - day.weekday),
  ReportGroup.month => DateTime.utc(day.year, day.month),
};

/// Every bucket in the range, so a quiet one shows as zero.
List<DateTime> bucketsBetween(DateTime from, DateTime to, ReportGroup group) {
  final List<DateTime> out = <DateTime>[];
  for (DateTime day = from; !day.isAfter(to); day = addDays(day, 1)) {
    final DateTime bucket = bucketOf(day, group);
    if (out.isEmpty || out.last != bucket) out.add(bucket);
  }
  return out;
}

/// The short axis label of a bucket.
String bucketTick(DateTime value, ReportGroup group) => DateFormat(
  group == ReportGroup.month ? 'MMM yy' : 'dd MMM',
  'en_US',
).format(DateTime(value.year, value.month, value.day));

/// The bucket in words.
String bucketTitle(DateTime value, ReportGroup group) => switch (group) {
  ReportGroup.day => formatPlainDate(value),
  ReportGroup.week => 'Week of ${formatPlainDate(value)}',
  ReportGroup.month => DateFormat(
    'MMM yyyy',
    'en_US',
  ).format(DateTime(value.year, value.month)),
};

/// The days behind one attendance row: its whole week or month, clipped to the
/// range on screen. Mirrors the console's `whoCameHref`.
({DateTime on, DateTime to}) bucketDays(DateTime bucket, ReportPeriod period) {
  final DateTime end = switch (period.groupBy) {
    ReportGroup.day => bucket,
    ReportGroup.week => addDays(bucket, 6),
    ReportGroup.month => DateTime.utc(bucket.year, bucket.month + 1, 0),
  };
  return (
    on: bucket.isBefore(period.from) ? period.from : bucket,
    to: end.isAfter(period.to) ? period.to : end,
  );
}
