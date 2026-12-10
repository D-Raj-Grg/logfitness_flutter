// How long ago a member last came, in words a desk can read at a glance.
//
// The Dart side of the console's `lib/last-visit.ts`, with the same four
// answers. `member_overview.last_visit_on` is the newest attendance row's
// org-local `attended_on`, and `today` comes from `todayInOrgTimezone()`, so
// the difference is whole calendar days with no time-of-day drift -- do not
// compute it from `DateTime.now()` and an instant.
import 'package:logfitness_flutter/domain/format/day_range.dart';

/// What to show for a member's last visit.
class LastVisit {
  const LastVisit({
    required this.label,
    required this.short,
    required this.never,
  });

  /// "Never", "Today", "Yesterday" or "N days ago".
  final String label;

  /// [label] for a list row, where it stands without a "Last visit" caption:
  /// "Never seen", "Today", "Yesterday" or "Nd ago".
  final String short;

  /// True for a member with no check-in at all, which is a different thing to
  /// say about a person than any date -- the caller may style it apart.
  final bool never;
}

/// [lastVisitOn] against [today], both date-only values.
LastVisit lastVisitLabel(DateTime? lastVisitOn, DateTime today) {
  if (lastVisitOn == null) {
    return const LastVisit(label: 'Never', short: 'Never seen', never: true);
  }
  final int days = daysBetween(lastVisitOn, today);
  // Zero or negative: a visit "after" today means the two clocks disagree by
  // an evening, and the honest reading is still "today".
  if (days <= 0) {
    return const LastVisit(label: 'Today', short: 'Today', never: false);
  }
  if (days == 1) {
    return const LastVisit(
      label: 'Yesterday',
      short: 'Yesterday',
      never: false,
    );
  }
  return LastVisit(
    label: '$days days ago',
    short: '${days}d ago',
    never: false,
  );
}
