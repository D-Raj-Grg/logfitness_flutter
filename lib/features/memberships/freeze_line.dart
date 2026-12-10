// What the app says about a membership's freeze, and the arithmetic behind a
// freeze booking -- the console's `freezeLine()` (`member-action-panel.tsx`)
// and `FreezeForm` (`membership-status-forms.tsx`) as pure functions.
//
// Why pure and why here: a freeze is no longer a free-form pause. It is booked
// for a fixed length -- the plan's free freeze days, capped at 7 -- taken once
// per membership, and it can be switched off for the whole gym. When the
// desk cannot freeze, the useful thing is to say *why* in the console's own
// words ("Turned off", "Not on this plan", "Used: ..."), and the same sentence
// has to appear wherever the Freeze action is hidden or disabled. Keeping the
// wording in one function means the member profile, the actions tab and the
// tests cannot drift apart. The server refuses the same cases on its own
// (`freeze_membership`), so nothing here is access control.
import 'dart:math' as math;

import 'package:logfitness_flutter/data/memberships/membership.dart';
import 'package:logfitness_flutter/data/memberships/membership_freeze.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/memberships/membership_action_labels.dart';

/// One freeze is never longer than this, whatever the plan allows.
/// `least(7, freeze_days)` in `freeze_membership`.
const int kMaxFreezeDays = 7;

/// How many days a freeze on [membership] is booked for: the plan's free
/// freeze days, capped at [kMaxFreezeDays]. Zero means it cannot be frozen.
int freezeLength(Membership membership) =>
    math.min(kMaxFreezeDays, membership.freezeDays);

/// The day the membership resumes if it is frozen from [today] for [days].
///
/// [today] has to be the gym's today (`todayInOrgTimezone()`), not the
/// phone's: `freeze_membership` stamps the start from `org_today(org_id)` and
/// refuses a resume date more than `days` after it.
DateTime freezeResumeDate({required DateTime today, required int days}) =>
    plainDate(today).add(Duration(days: days));

/// The freeze a membership has already used, for the "Used: ..." line.
class FreezeUsed {
  const FreezeUsed({required this.days, this.frozenOn});

  final int days;

  /// Null for a freeze from before the history table (2026-12-02), which left
  /// only the `frozen_days` sum behind.
  final DateTime? frozenOn;
}

/// The freeze [membership] has already used, if any.
///
/// Same reading as the console's member page: a row of this membership that
/// credited at least a day (an open row is the freeze running now, and a 0-day
/// row was a same-day mistake -- neither counts as used), else the
/// `frozen_days` sum for freezes that predate the history.
FreezeUsed? freezeUsedFor(
  Membership? membership,
  List<MembershipFreeze> freezes,
) {
  if (membership == null) {
    return null;
  }
  for (final MembershipFreeze row in freezes) {
    if (row.membershipId == membership.id && (row.days ?? 0) > 0) {
      return FreezeUsed(days: row.days!, frozenOn: row.frozenOn);
    }
  }
  if (membership.frozenDays > 0) {
    return FreezeUsed(days: membership.frozenDays);
  }
  return null;
}

/// What the profile says about [m]'s freeze, in one short line.
///
/// In the order the console checks, so the most general reason wins: the gym
/// has it switched off, then the plan does not include it, then this
/// membership has already used its one freeze, then the length on offer.
///
/// [available] is the server's `member_overview.freeze_available` -- the same
/// number that decides whether the Freeze tile is live -- so the line and the
/// tile cannot disagree: at 0 the line reads "Used" and never "7 days
/// available". [used] carries the details for the `Used: N days, DATE` form;
/// without it a spent freeze reads plain "Used".
String freezeLine({
  required bool orgEnabled,
  required Membership m,
  required int available,
  FreezeUsed? used,
}) {
  if (!orgEnabled) {
    return 'Turned off';
  }
  if (m.freezeDays == 0) {
    return 'Not on this plan';
  }
  if (used != null) {
    final String days = dayCount(used.days);
    final DateTime? on = used.frozenOn;
    return on == null ? 'Used: $days' : 'Used: $days, ${formatPlainDate(on)}';
  }
  // A membership that has not started cannot be frozen yet; it can say how
  // long its freeze will be.
  if (m.status == MembershipStatus.upcoming) {
    return '${dayCount(freezeLength(m))}, once it starts';
  }
  return available > 0 ? '${dayCount(available)} available' : 'Used';
}

/// What a running freeze says about itself on the profile: "Frozen 7 days, 3
/// left" for a booked one, "Frozen 5 days" for an old open-ended one that only
/// knows how long it has run.
///
/// [today] is the gym's today.
String frozenDaysLine(Membership m, DateTime today) {
  final DateTime? on = m.frozenOn;
  final DateTime? until = m.frozenUntil;
  if (on != null && until != null) {
    final int planned = until.difference(on).inDays;
    final int left = math.max(until.difference(plainDate(today)).inDays, 0);
    return 'Frozen ${dayCount(planned)}, $left left';
  }
  final int paused = on == null
      ? 0
      : math.max(plainDate(today).difference(on).inDays, 0);
  return 'Frozen ${dayCount(paused)}';
}

/// Days this member has been frozen in total: what the memberships have
/// already credited to their end dates (`frozen_days`, which also covers
/// freezes from before the history table), plus what a running freeze has
/// paused so far.
///
/// Computed from the memberships rather than by summing the history rows, for
/// exactly that reason. [today] is the gym's today.
int frozenDaysTotal(List<Membership> memberships, DateTime today) {
  final DateTime day = plainDate(today);
  int total = 0;
  for (final Membership m in memberships) {
    total += m.frozenDays;
    final DateTime? on = m.frozenOn;
    if (m.status == MembershipStatus.frozen && on != null) {
      total += math.max(day.difference(on).inDays, 0);
    }
  }
  return total;
}

/// Days the freeze history rows account for: a closed row counts what it
/// credited, a running one only what has elapsed -- the same reading
/// [frozenDaysTotal] gives a running freeze, so the two are comparable.
///
/// History rows exist only from 2026-12-02, so this is a floor under the
/// member's true total, never a replacement for it. [today] is the gym's today.
int freezeRowsDays(List<MembershipFreeze> freezes, DateTime today) {
  final DateTime day = plainDate(today);
  int total = 0;
  for (final MembershipFreeze row in freezes) {
    total += row.resumedOn != null
        ? (row.days ?? 0)
        : math.max(day.difference(row.frozenOn).inDays, 0);
  }
  return total;
}
