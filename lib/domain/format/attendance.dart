// How long someone has been in the building, spoken the way staff say it.
//
// The Dart counterpart of `formatMinutesIn` in `logfitness_saas/lib/attendance.ts`:
// the "in for ..." line of the In the gym now roster and the Duration of a
// finished visit on the member's attendance tab both read it, so a duration
// reads the same wherever it is shown.

/// "45 min", "2 hr", "1 hr 15 min". Rounds to whole minutes and never goes
/// negative: a check-out that lands a moment before its check-in (two devices,
/// two clocks) is "0 min", not "-1 min".
String formatMinutesIn(num minutes) {
  final int safe = minutes.round() < 0 ? 0 : minutes.round();
  if (safe < 60) {
    return '$safe min';
  }

  final int hours = safe ~/ 60;
  final int rest = safe % 60;
  return rest == 0 ? '$hours hr' : '$hours hr $rest min';
}
