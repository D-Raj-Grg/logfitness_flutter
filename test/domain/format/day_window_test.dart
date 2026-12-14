// The From / To rules shared by the drawer and the attendance log. The
// collection-specific behaviour (a null `on` meaning "the org's today") is
// pinned in `collection_range_test.dart`; this is the plain window.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/format/day_window.dart';

void main() {
  final DateTime today = DateTime.utc(2026, 12, 10);

  test('lastDays ends today and counts both ends', () {
    final DayWindow week = DayWindow.lastDays(7, today);
    expect(week.on, DateTime.utc(2026, 12, 4));
    expect(week.to, today);
    expect(week.isSpan, isTrue);
  });

  test('one day is a single day, not a span', () {
    expect(DayWindow.lastDays(1, today), DayWindow.day(today));
    expect(DayWindow.day(today).isSpan, isFalse);
    expect(DayWindow.day(today).end, today);
  });

  test('a one-day span equals the single day', () {
    expect(DayWindow(on: today, to: today), DayWindow.day(today));
    expect(
      DayWindow(on: today, to: today).hashCode,
      DayWindow.day(today).hashCode,
    );
    expect(DayWindow(on: today, to: today).isSpan, isFalse);
  });

  test('From past To leaves the single day', () {
    final DayWindow window = DayWindow(
      on: DateTime.utc(2026, 12, 1),
      to: DateTime.utc(2026, 12, 3),
    ).withFrom(DateTime.utc(2026, 12, 8));
    expect(window, DayWindow.day(DateTime.utc(2026, 12, 8)));
  });

  test('To before From is repaired by letting the earlier day lead', () {
    final DayWindow window = DayWindow.day(
      DateTime.utc(2026, 12, 8),
    ).withTo(DateTime.utc(2026, 12, 2));
    expect(window.on, DateTime.utc(2026, 12, 2));
    expect(window.to, DateTime.utc(2026, 12, 8));
  });

  test('titles read as one day or a span', () {
    expect(DayWindow.day(today).title, '10 Dec 2026');
    expect(DayWindow.lastDays(7, today).title, '04 Dec 2026 – 10 Dec 2026');
  });
}
