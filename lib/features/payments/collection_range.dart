// The drawer's date window, and what the pickers and quick-range chips do to
// it.
//
// Kept out of the screen as a plain value so the rules are testable without a
// widget and without a clock: every method takes the org's `today` as an
// argument. That argument is the point. "Last 7 days" is measured against the
// gym's calendar -- `todayInOrgTimezone()`, the Dart side of the console's
// `todayInTimezone()` -- and never against the phone's, which at 00:30 in
// Kathmandu is still yesterday in UTC.
//
// Parity target: `PaymentsFilters` in the console's
// `components/payments/payments-filters.tsx` (QUICK_RANGES, and the From / To
// inputs with `max={to}` / `min={on}`).
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/domain/format/day_window.dart';

/// The chips under the pickers. Labels are the console's, word for word.
enum CollectionQuickRange {
  today('Today', 1),
  last7('Last 7 days', 7),
  last30('Last 30 days', 30);

  const CollectionQuickRange(this.label, this.days);

  final String label;

  /// How many days the window covers, ending today.
  final int days;
}

/// The window the sheet is showing: `on .. to`, both ends inclusive.
///
/// `on == null` is "the gym's own today", resolved inside `daily_collection`
/// rather than from this phone's date. `to == null` is "just [on]" -- the
/// function reads an omitted `p_to` as the single day.
class CollectionRange {
  const CollectionRange({this.on, this.to});

  /// A quick range ending [today]. "Today" stays the open default (`on` null)
  /// so the common case still never depends on the phone's clock; the others
  /// are explicit dates because they have to be.
  factory CollectionRange.quick(CollectionQuickRange range, DateTime today) {
    if (range == CollectionQuickRange.today) {
      return const CollectionRange();
    }
    return CollectionRange(on: addDays(today, -(range.days - 1)), to: today);
  }

  final DateTime? on;
  final DateTime? to;

  /// Whether this window is exactly [range] as of [today].
  ///
  /// Today picked by hand counts as the Today chip: the answer is the same
  /// sheet either way.
  bool isQuick(CollectionQuickRange range, DateTime today) {
    if (range == CollectionQuickRange.today) {
      final DateTime start = on ?? today;
      return start == today && (to == null || to == today);
    }
    return on == addDays(today, -(range.days - 1)) && to == today;
  }

  /// Whether the window covers more than one day.
  bool get isSpan => on != null && to != null && to != on;

  /// What the bar above the sheet says: "Today", one day, or "A \u2013 B".
  String get title {
    final DateTime? start = on;
    return start == null ? 'Today' : DayWindow(on: start, to: to).title;
  }

  /// The From date was picked. The picking rules are [DayWindow]'s -- the
  /// attendance log's date controls obey the same ones.
  ///
  /// A To that would now fall before it is dropped, leaving the single day:
  /// a backwards window is a typo, not a question, and the alternative is an
  /// empty sheet that reads as "nothing collected".
  CollectionRange withFrom(DateTime picked, DateTime today) =>
      _from(DayWindow(on: on ?? today, to: to).withFrom(picked));

  /// The To date was picked.
  ///
  /// With no From yet the window starts at [today], so picking an earlier To
  /// reads "that day up to now" rather than a window that ends in the past
  /// and starts in the future.
  CollectionRange withTo(DateTime picked, DateTime today) =>
      _from(DayWindow(on: on ?? today, to: to).withTo(picked));

  static CollectionRange _from(DayWindow window) =>
      CollectionRange(on: window.on, to: window.to);

  @override
  bool operator ==(Object other) =>
      other is CollectionRange && other.on == on && other.to == to;

  @override
  int get hashCode => Object.hash(on, to);
}
