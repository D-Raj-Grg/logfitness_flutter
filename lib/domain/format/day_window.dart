// A window of calendar days -- `on .. to`, both ends inclusive -- and what the
// From / To pickers do to it.
//
// Two screens ask the same question of their date controls (Check-in's History and the
// drawer's collection sheet), so the rules live once, here, as a plain value:
// no widget, no clock. Every method that needs "today" is handed it, because
// today is the *org's* (`todayInOrgTimezone()`, the Dart side of the console's
// `todayInTimezone()`) and never the phone's -- at 00:30 in Kathmandu the
// phone's UTC date is still yesterday.
//
// Parity target: the console's `DayRangePicker` and `PaymentsFilters`: From is
// capped at To, To is floored at From, and a backwards range is a typo, not a
// question -- so it is repaired here rather than shown as an empty list that
// reads as "nobody came".
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';

class DayWindow {
  /// [to] null means "just [on]". Normalise through [withFrom] / [withTo]
  /// rather than building a one-day span by hand: `to == on` is the same
  /// window as `to == null` and the two should not compare unequal.
  const DayWindow({required this.on, this.to});

  /// One day.
  const DayWindow.day(DateTime day) : this(on: day);

  /// The [days] days ending [today], both ends inclusive.
  factory DayWindow.lastDays(int days, DateTime today) => days <= 1
      ? DayWindow(on: today)
      : DayWindow(on: addDays(today, -(days - 1)), to: today);

  final DateTime on;
  final DateTime? to;

  /// The last day of the window: [to], or [on] for a single day.
  DateTime get end => to ?? on;

  /// Whether the window covers more than one day.
  bool get isSpan => to != null && to != on;

  /// "10 Dec 2026", or "04 Dec 2026 – 10 Dec 2026".
  String get title => isSpan
      ? '${formatPlainDate(on)} – ${formatPlainDate(to!)}'
      : formatPlainDate(on);

  /// The From date was picked.
  ///
  /// A To that would now fall before it is dropped, leaving the single day.
  DayWindow withFrom(DateTime picked) {
    final DateTime? end = to;
    if (end == null || !end.isAfter(picked)) {
      return DayWindow(on: picked);
    }
    return DayWindow(on: picked, to: end);
  }

  /// The To date was picked. Whichever end is earlier leads, and a To equal to
  /// the From is the single day, not a one-day span.
  DayWindow withTo(DateTime picked) {
    if (picked.isBefore(on)) {
      return DayWindow(on: picked, to: on);
    }
    return DayWindow(on: on, to: picked == on ? null : picked);
  }

  @override
  bool operator ==(Object other) =>
      other is DayWindow && other.on == on && other.end == end;

  @override
  int get hashCode => Object.hash(on, end);
}
