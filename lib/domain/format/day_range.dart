// Calendar-day arithmetic on date-only values.
//
// The Dart side of the console's `addDays` / `daysBetween` in
// `logfitness_saas/lib/format.ts`. Both work on the date-only shape
// `plain_date.dart` describes -- a [DateTime] pinned to UTC midnight -- and do
// their sums in UTC, so neither the phone's offset nor a daylight-saving
// change anywhere can move a day. `DateTime.now().subtract(Duration(days: 6))`
// can, and that is the bug this file exists to avoid: "last 7 days" is a
// question about the gym's calendar, not about 144 hours.
//
// Callers get "today" from `todayInOrgTimezone()` in `dates.dart` and pass it
// in, which also keeps everything built on this testable without a clock.

/// [day] moved by [days] calendar days, as a UTC-midnight date-only value.
///
/// Reads the year, month and day off [day] rather than its instant, so a local
/// value and a UTC one naming the same day give the same answer.
DateTime addDays(DateTime day, int days) =>
    DateTime.utc(day.year, day.month, day.day + days);

/// Whole calendar days from [from] to [to]; negative when [to] is earlier.
int daysBetween(DateTime from, DateTime to) {
  final DateTime start = DateTime.utc(from.year, from.month, from.day);
  final DateTime end = DateTime.utc(to.year, to.month, to.day);
  return end.difference(start).inDays;
}
