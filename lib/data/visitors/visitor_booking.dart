// Visits booked in the members' app: the rules that are not a query.
//
// The Dart twin of `logfitness_saas/lib/visitor-booking.ts` plus the matching
// half of `listAppBookingHints` in `lib/db/visitors.ts`. Pure on purpose -- the
// repository fetches the candidate rows and hands them here -- so the question
// "is this number a member's, has this person been in before" can be tested
// without a client, and so the screen and the controller agree on what a
// pending booking is without either of them restating it.
//
// STAFF ONLY. The booking endpoint answers a member and a stranger identically
// so that nobody can probe the gym's member list through it. Nothing in this
// file may ever be computed on, or reach, a path the booking's own caller can
// get to.
import 'package:logfitness_flutter/data/visitors/visitor.dart';
import 'package:logfitness_flutter/domain/format/msisdn.dart';

/// The labels [visitDateLabel] answers with, exactly as the console words them.
const String kVisited = 'Visited';
const String kWantsToVisit = 'Wants to visit';
const String kWantedToVisit = 'Wanted to visit';

/// What the visit date means for this row, as the console words it:
/// "Visited" for a walk-in or someone marked Arrived, "Wants to visit" for a
/// booking still to come (today included), "Wanted to visit" once the day has
/// passed without them arriving.
///
/// [today] is the gym's own today (`todayInOrgTimezone()`), not the device's:
/// a phone on another timezone must not turn a booking for today into a no-show.
/// Both dates are date-only values pinned to UTC midnight, so they compare as
/// calendar days.
String visitDateLabel(Visitor visitor, DateTime today) {
  if (!visitor.isPendingAppBooking) {
    return kVisited;
  }
  return visitor.visitedOn.isBefore(today) ? kWantedToVisit : kWantsToVisit;
}

/// A deliberately loose ILIKE pattern for a normalised mobile: the ten digits
/// in order with anything between them, so "98123 45678" and "+977-9812345678"
/// are both candidates. PostgREST cannot normalise a column, so the database
/// narrows and [normaliseMsisdn] makes the exact call on each candidate.
String looseMsisdnPattern(String msisdn) => '%${msisdn.split('').join('%')}%';

/// A member whose number is the booking's.
class AppBookingMemberMatch {
  const AppBookingMemberMatch({required this.id, required this.memberCode});

  final String id;
  final String memberCode;
}

/// What the desk should know about an app booking before they ring back: is the
/// number a member's already, and has the person been in before.
class AppBookingHint {
  const AppBookingHint({this.member, this.visitedBefore = false});

  final AppBookingMemberMatch? member;
  final bool visitedBefore;
}

/// A member row as the hint lookup selects it: `id, member_code, phone`.
///
/// `members`, not `member_overview`: the view computes dues and visit history
/// per row, and a hint needs only the code and the number.
typedef HintMemberRow = ({String id, String memberCode, String phone});

/// A visitor row as the hint lookup selects it:
/// `id, phone, created_at, source, arrived_at`.
typedef HintVisitorRow = ({
  String id,
  String phone,
  DateTime createdAt,
  String source,
  DateTime? arrivedAt,
});

/// Hints for the app bookings in [rows], keyed by visitor id. Other rows get no
/// entry, and neither does a booking whose number is not a Nepali mobile.
///
/// Numbers are compared by their normalised form, not their spelling.
/// "Visited before" counts a desk visitor logged earlier, or an app booking
/// that was marked arrived -- a booking nobody turned up for is not a visit --
/// and never the booking itself or anything created after it.
Map<String, AppBookingHint> appBookingHints({
  required List<Visitor> rows,
  required List<HintMemberRow> members,
  required List<HintVisitorRow> others,
}) {
  final byPhone = <String, AppBookingMemberMatch>{};
  for (final member in members) {
    final phone = normaliseMsisdn(member.phone);
    if (phone != null && !byPhone.containsKey(phone)) {
      byPhone[phone] = AppBookingMemberMatch(
        id: member.id,
        memberCode: member.memberCode,
      );
    }
  }

  // Re-keyed on the normalised number, so the comparison below is exact.
  final earlier = <HintVisitorRow>[];
  for (final other in others) {
    final phone = normaliseMsisdn(other.phone);
    if (phone != null) {
      earlier.add((
        id: other.id,
        phone: phone,
        createdAt: other.createdAt,
        source: other.source,
        arrivedAt: other.arrivedAt,
      ));
    }
  }

  final hints = <String, AppBookingHint>{};
  for (final booking in rows) {
    if (!booking.isAppBooking) {
      continue;
    }
    final phone = normaliseMsisdn(booking.phone);
    if (phone == null) {
      continue;
    }
    hints[booking.id] = AppBookingHint(
      member: byPhone[phone],
      visitedBefore: earlier.any(
        (other) =>
            other.phone == phone &&
            other.id != booking.id &&
            other.createdAt.isBefore(booking.createdAt) &&
            (other.source == kVisitorSourceDesk || other.arrivedAt != null),
      ),
    );
  }
  return hints;
}
