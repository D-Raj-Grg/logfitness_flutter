// Mirrors `public.visitors`. See
// `logfitness_saas/supabase/migrations/20260908110100_visitors.sql`.
//
// A log, not a CRM. One row per person who walked in, four statuses, one
// note, and a conversion that points at the member they became. The scope
// decision is recorded in `logfitness_saas/PLANNING.md` §4: no reminders, no
// assignment, no campaigns, no funnel report.
//
// Verified field-for-field against the live schema on 2026-09-09. `source` and
// `arrived_at` were added by `20261207100000_visit_requests.sql`: a person who
// books a visit in the members' app lands here as `source = 'app'`, and stays a
// promise rather than a visit until the desk taps Arrived (`arrived_at`).
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';

part 'visitor.freezed.dart';
part 'visitor.g.dart';

/// `visitors.source` for someone the desk logged by hand. The column default.
const String kVisitorSourceDesk = 'desk';

/// `visitors.source` for a visit booked in the members' app. A plain string,
/// not an enum, on purpose: an unknown value from a newer backend must not
/// stop the log from rendering, and the only question the app ever asks of it
/// is "is it `app`".
const String kVisitorSourceApp = 'app';

@freezed
abstract class Visitor with _$Visitor {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory Visitor({
    required String id,
    required String orgId,
    // The branch they walked into. Not nullable upstream: a walk-in happens
    // somewhere, and it is what scopes who may write the row.
    required String branchId,
    required VisitorKind kind,
    required String fullName,
    required String phone,
    // `date`. Filled by the `set_visitor_defaults` trigger from the org's own
    // today, and left editable so the desk can log yesterday's walk-in this
    // morning.
    @PlainDateConverter() required DateTime visitedOn,
    String? note,
    String? interestedPlanId,
    required VisitorStatus status,
    // `'desk'` or `'app'`. Absent from an older row or a trimmed select, which
    // is a desk visitor -- the column default.
    @Default(kVisitorSourceDesk) String source,
    // When the desk marked an app booking Arrived (`mark_visitor_arrived`).
    // Null for a desk visitor and for a booking nobody has turned up for.
    DateTime? arrivedAt,
    String? convertedMemberId,
    DateTime? convertedAt,
    String? createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _Visitor;

  const Visitor._();

  factory Visitor.fromJson(Map<String, dynamic> json) =>
      _$VisitorFromJson(json);

  /// True once this walk-in has been registered as a member. The database's
  /// `visitors_converted_shape` constraint guarantees the member id and the
  /// timestamp move together with the status, so any one of the three is a
  /// sound test.
  bool get isConverted => status == VisitorStatus.converted;

  /// Booked in the members' app, whether or not they have turned up yet.
  bool get isAppBooking => source == kVisitorSourceApp;

  /// Booked in the app and not yet walked in: the one state the desk acts on.
  ///
  /// Until Arrived this is a promise, not a visit -- no SMS of any kind goes to
  /// it (owner decision, 2026-12-07; `visitor_message_target` refuses it) and
  /// its date is the day the person *wants* to come. A booking that has since
  /// become a member is not waiting for anything, so `converted` is excluded.
  /// Mirrors `isPendingAppBooking` in `logfitness_saas/lib/visitor-booking.ts`.
  bool get isPendingAppBooking =>
      isAppBooking && arrivedAt == null && !isConverted;

  /// The rows the desk still owes a callback. Mirrors the partial index
  /// `visitors_open_idx` upstream.
  bool get isOpen =>
      status == VisitorStatus.isNew || status == VisitorStatus.contacted;
}
