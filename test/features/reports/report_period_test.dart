// The date ranges the reports send, as the console's `resolvePeriod` and bucket
// helpers compute them.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

void main() {
  final DateTime today = d(2026, 12, 11);

  ReportPeriod of(PeriodPreset preset, {DateTime? from, DateTime? to}) =>
      ReportPeriod.resolve(
        today,
        preset: preset,
        customFrom: from,
        customTo: to,
      );

  test('defaults to the last 30 days by day', () {
    final ReportPeriod p = ReportPeriod.resolve(today);
    expect(
      (p.from, p.to, p.groupBy),
      (d(2026, 11, 12), today, ReportGroup.day),
    );
  });

  test('each preset ends today', () {
    expect(of(PeriodPreset.today).from, today);
    expect(of(PeriodPreset.last7).from, d(2026, 12, 5));
    expect(of(PeriodPreset.month).from, d(2026, 12, 1));
  });

  test(
    'a custom range is swapped when backwards, and defaults like the web',
    () {
      final ReportPeriod swapped = of(
        PeriodPreset.custom,
        from: d(2026, 10, 9),
        to: d(2026, 10, 1),
      );
      expect((swapped.from, swapped.to), (d(2026, 10, 1), d(2026, 10, 9)));
      final ReportPeriod open = of(PeriodPreset.custom);
      expect((open.from, open.to), (d(2026, 11, 11), today));
    },
  );

  test('today is the gym day, not the UTC one', () {
    // 18:20 UTC on the 10th is 00:05 on the 11th in Kathmandu.
    final DateTime wall = orgWallClock(DateTime.utc(2026, 12, 10, 18, 20));
    expect((wall.day, wall.hour), (11, 0));
  });

  test('upTo drops days still to come', () {
    final ReportPeriod p = of(
      PeriodPreset.custom,
      from: d(2026, 12, 1),
      to: d(2026, 12, 31),
    );
    expect(p.upTo(today).to, today);
    final ReportPeriod later = of(
      PeriodPreset.custom,
      from: d(2027, 1, 1),
      to: d(2027, 1, 31),
    );
    expect(later.upTo(today).to, d(2027, 1, 31));
  });

  test('chart grouping is the coarser of asked and legible', () {
    ReportGroup group(int days, ReportGroup asked, int maxDaily) =>
        chartGrouping(asked, d(2026, 1, 1), d(2026, 1, days), maxDaily);
    expect(group(45, ReportGroup.day, 45), ReportGroup.day);
    expect(group(46, ReportGroup.day, 45), ReportGroup.week);
    expect(group(201, ReportGroup.day, 45), ReportGroup.month);
    expect(group(3, ReportGroup.month, 45), ReportGroup.month);
    expect(group(15, ReportGroup.day, 14), ReportGroup.week);
  });

  test('weeks start on Monday, as report_period() does', () {
    // 11 Dec 2026 is a Friday.
    expect(bucketOf(today, ReportGroup.week), d(2026, 12, 7));
    expect(bucketOf(d(2026, 12, 13), ReportGroup.week), d(2026, 12, 7));
    expect(bucketOf(d(2026, 12, 14), ReportGroup.week), d(2026, 12, 14));
    expect(
      bucketsBetween(d(2026, 11, 29), d(2026, 12, 8), ReportGroup.week),
      <DateTime>[d(2026, 11, 23), d(2026, 11, 30), d(2026, 12, 7)],
    );
    expect(
      bucketsBetween(d(2026, 11, 29), d(2026, 12, 8), ReportGroup.month),
      <DateTime>[d(2026, 11, 1), d(2026, 12, 1)],
    );
  });

  test('the days behind a row are clipped to the range', () {
    final ReportPeriod p = ReportPeriod(
      preset: PeriodPreset.custom,
      from: d(2026, 11, 12),
      to: d(2026, 12, 11),
      groupBy: ReportGroup.month,
    );
    expect(bucketDays(d(2026, 11, 1), p), (
      on: d(2026, 11, 12),
      to: d(2026, 11, 30),
    ));
    expect(bucketDays(d(2026, 12, 1), p), (
      on: d(2026, 12, 1),
      to: d(2026, 12, 11),
    ));
  });
}
