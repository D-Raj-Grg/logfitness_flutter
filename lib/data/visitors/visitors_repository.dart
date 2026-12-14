// The walk-in log. Mirrors the web console's `logfitness_saas/lib/db/visitors.ts`
// function for function, against the same table and the same RPC --
// `logfitness_saas/supabase/migrations/20260908110100_visitors.sql`.
//
// Parity is the point, not a coincidence: the desk staff who log a walk-in on
// a phone and the manager who works the callback list on the console are
// looking at one log. If the two clients disagree about what "open" means, or
// about which write moves a visitor to `converted`, the log stops being a
// single record of who came in. Every deviation from the TypeScript is
// commented where it happens.
//
// A repository is the only thing that touches `supabase` (PLANNING.md §6).
// Controllers call repositories; widgets call controllers.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/data/visitors/visitor.dart';
import 'package:logfitness_flutter/data/visitors/visitor_booking.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/msisdn.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'visitors_repository.g.dart';

/// The status filter the list offers. Mirrors the console's
/// `status?: VisitorStatus | 'open'`.
///
/// [open] is the working view -- everyone the desk still owes a callback --
/// and it must expand to exactly the two statuses carried by the partial
/// index `visitors_open_idx` upstream, or the query stops using it.
enum VisitorStatusFilter {
  open(<VisitorStatus>[VisitorStatus.isNew, VisitorStatus.contacted]),
  isNew(<VisitorStatus>[VisitorStatus.isNew]),
  contacted(<VisitorStatus>[VisitorStatus.contacted]),
  converted(<VisitorStatus>[VisitorStatus.converted]),
  lost(<VisitorStatus>[VisitorStatus.lost]);

  const VisitorStatusFilter(this.statuses);

  /// The `visitor_status` values this filter selects, in wire form.
  final List<VisitorStatus> statuses;

  List<String> toDb() =>
      statuses.map((status) => status.toDb()).toList(growable: false);
}

/// The order of the log, applied by the database so it holds across pages.
enum VisitorSort {
  /// The log's own order: newest visit first, or under the app filter who is
  /// still to come, soonest first.
  standard,
  oldest,
  name,
}

/// What the list is narrowed to. Mirrors `VisitorListFilter` in
/// `logfitness_saas/lib/db/visitors.ts`.
///
/// None of these are a security boundary. RLS already bounds the rows to the
/// caller's org before any of this is applied -- see [VisitorsRepository].
class VisitorListFilter {
  const VisitorListFilter({
    this.branchIds,
    this.status,
    this.kind,
    this.source,
    this.query,
    this.visitedFrom,
    this.visitedTo,
    this.sort = VisitorSort.standard,
    this.page = 1,
    this.pageSize = 20,
  });

  /// `null` = every branch RLS allows, which is what an owner sees by
  /// default. An empty list is a real filter that matches nothing, so it is
  /// not treated as "all" -- the branch switcher must never silently widen.
  final List<String>? branchIds;

  final VisitorStatusFilter? status;
  final VisitorKind? kind;

  /// [kVisitorSourceApp] = bookings made in the members' app, or `null` for
  /// every source. Mirrors `source?: 'app'` in the console.
  ///
  /// They are listed soonest day first: the desk is looking ahead at who is
  /// coming, not back at who came.
  final String? source;

  /// Free text over name and phone.
  final String? query;

  /// Date-only bounds on `visited_on`, inclusive.
  ///
  /// Not in the console's filter: the phone list is a day's work at a
  /// counter ("who walked in this week"), where the console pages a whole
  /// log. Both go over the wire through [plainDateToWire], never as an
  /// instant -- `visited_on` is a `date` and an offset would move the day.
  final DateTime? visitedFrom;
  final DateTime? visitedTo;

  final VisitorSort sort;

  final int page;
  final int pageSize;
}

/// One page of the log. Mirrors `VisitorListResult`.
///
/// [total] counts the whole filtered set, not the page, so the footer can say
/// what is being left out.
class VisitorPage {
  const VisitorPage({
    required this.rows,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<Visitor> rows;
  final int total;
  final int page;
  final int pageSize;

  bool get hasMore => page * pageSize < total;
}

/// Sentinel for "do not touch this column", so that passing `null` to
/// [VisitorsRepository.updateVisitor] can mean "clear it" -- a note the desk
/// deleted and a note it did not edit are different writes, and Dart's
/// optional-null idiom cannot tell them apart on its own.
const Object visitorFieldUnchanged = Object();

/// Builds the PostgREST `or` filter for the free-text search, or `null` when
/// there is nothing to search for.
///
/// Kept as a pure function so it can be tested without a client, and written
/// character-for-character like the console's: name matches anywhere, phone
/// matches from the start, because a partial phone is typed left to right.
///
/// `%`, `_`, `,` and the parentheses are stripped rather than escaped: they
/// are the syntax of the `or` expression itself, and none of them is a
/// meaningful character in a Nepali name or a phone number.
String? visitorSearchFilter(String? term) {
  final trimmed = term?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return null;
  }
  final escaped = trimmed.replaceAll(RegExp(r'[%_,()]'), ' ').trim();
  if (escaped.isEmpty) {
    return null;
  }
  return 'full_name.ilike.%$escaped%,phone.ilike.$escaped%';
}

/// One column of the log's sort.
typedef VisitorSortKey = ({String column, bool ascending, bool nullsFirst});

/// The log's sort, newest visit first -- or, under the app filter, who is still
/// to come first.
///
/// The last key is `id` either way, and that is what makes paging safe: rows
/// written in one transaction share `created_at`, and without a unique final
/// sort key a row can land on two pages while another lands on none.
///
/// Under the app filter an un-arrived booking has a null `arrived_at`, and
/// nulls lead a descending sort, so the waiting rows come first, soonest day
/// first; then the ones who did arrive, latest arrival first. Old no-shows
/// still sort by their day among the waiting rows, which is the desk's cue to
/// clear them. Mirrors the `source === 'app'` branch of `listVisitors` in the
/// console. A pure list rather than a builder chain so the order can be tested
/// without a client.
List<VisitorSortKey> visitorSortKeys({
  required String? source,
  VisitorSort sort = VisitorSort.standard,
}) {
  if (sort == VisitorSort.name) {
    return const <VisitorSortKey>[
      (column: 'full_name', ascending: true, nullsFirst: false),
      (column: 'id', ascending: true, nullsFirst: false),
    ];
  }
  if (sort == VisitorSort.oldest) {
    return const <VisitorSortKey>[
      (column: 'visited_on', ascending: true, nullsFirst: false),
      (column: 'created_at', ascending: true, nullsFirst: false),
      (column: 'id', ascending: true, nullsFirst: false),
    ];
  }
  if (source == kVisitorSourceApp) {
    return const <VisitorSortKey>[
      (column: 'arrived_at', ascending: false, nullsFirst: true),
      (column: 'visited_on', ascending: true, nullsFirst: false),
      (column: 'created_at', ascending: true, nullsFirst: false),
      (column: 'id', ascending: true, nullsFirst: false),
    ];
  }
  return const <VisitorSortKey>[
    (column: 'visited_on', ascending: false, nullsFirst: false),
    (column: 'created_at', ascending: false, nullsFirst: false),
    (column: 'id', ascending: false, nullsFirst: false),
  ];
}

/// The row a walk-in insert sends.
///
/// `visited_on` is optional although the column is not null: the
/// `set_visitor_defaults` trigger fills it from `org_today(org_id)` when it is
/// absent, which is the right answer at a counter in Kathmandu, where the
/// device clock's idea of "today" is not the org's. Sending one explicitly is
/// how the desk backdates yesterday's walk-in.
///
/// `created_by` is never sent: the same trigger takes it from
/// `jwt_staff_id()`. `status` is never sent either -- a new visitor is `new`
/// by column default, and the only other status this repository can reach is
/// through [VisitorsRepository.convertVisitor].
Map<String, dynamic> visitorInsertValues({
  required String orgId,
  required String branchId,
  required String fullName,
  required String phone,
  VisitorKind kind = VisitorKind.enquiry,
  DateTime? visitedOn,
  String? note,
  String? interestedPlanId,
}) {
  return <String, dynamic>{
    // Sent, not enforced. `is_org_member(org_id)` in the insert policy is
    // what makes a foreign org_id a `42501` instead of a cross-tenant write.
    'org_id': orgId,
    'branch_id': branchId,
    'kind': kind.toDb(),
    'full_name': fullName.trim(),
    'phone': phone.trim(),
    'note': note,
    'interested_plan_id': interestedPlanId,
    if (visitedOn != null) 'visited_on': plainDateToWire(visitedOn),
  };
}

/// The spellings a typed number is looked up under: as typed, and without its
/// spaces and hyphens. The console's `findVisitorByPhone`, no more: a `+977`
/// prefix, or spacing in the stored number alone, is not matched.
List<String> visitorPhoneSpellings(String phone) {
  final trimmed = phone.trim();
  return <String>{trimmed, trimmed.replaceAll(RegExp(r'[\s-]'), '')}.toList();
}

/// The patch an edit sends. Only the columns actually passed appear in it, so
/// a screen that edits one field does not rewrite the rest of the row.
///
/// Setting `status` to [VisitorStatus.converted] throws rather than sending:
/// `visitors_converted_shape` requires `converted_member_id` and
/// `converted_at` to move with the status, and `convert_visitor` is the only
/// write that moves all three. A plain update that tried would be rejected by
/// the constraint as a `23514` -- this turns a database round trip into a
/// programming error caught at the call site, and keeps the app from ever
/// offering a half-conversion.
Map<String, dynamic> visitorUpdateValues({
  Object? fullName = visitorFieldUnchanged,
  Object? phone = visitorFieldUnchanged,
  Object? kind = visitorFieldUnchanged,
  Object? visitedOn = visitorFieldUnchanged,
  Object? note = visitorFieldUnchanged,
  Object? interestedPlanId = visitorFieldUnchanged,
  Object? status = visitorFieldUnchanged,
}) {
  if (status == VisitorStatus.converted) {
    throw const AppFailure(
      FailureKind.invalid,
      'A visitor becomes a member by registering them, not by changing their '
      'status.',
    );
  }

  final values = <String, dynamic>{};
  if (!identical(fullName, visitorFieldUnchanged)) {
    values['full_name'] = (fullName as String).trim();
  }
  if (!identical(phone, visitorFieldUnchanged)) {
    values['phone'] = (phone as String).trim();
  }
  if (!identical(kind, visitorFieldUnchanged)) {
    values['kind'] = (kind as VisitorKind).toDb();
  }
  if (!identical(visitedOn, visitorFieldUnchanged)) {
    // A `date`, never an instant: see lib/domain/format/plain_date.dart.
    values['visited_on'] = plainDateToWire(visitedOn as DateTime);
  }
  if (!identical(note, visitorFieldUnchanged)) {
    values['note'] = note as String?;
  }
  if (!identical(interestedPlanId, visitorFieldUnchanged)) {
    values['interested_plan_id'] = interestedPlanId as String?;
  }
  if (!identical(status, visitorFieldUnchanged)) {
    // Only the three non-converted statuses reach here; converted threw
    // above, and clearing the status is not a thing the column allows.
    values['status'] = (status! as VisitorStatus).toDb();
  }
  return values;
}

/// How [VisitorsRepository.markVisitorArrived] reports a failure.
///
/// `mark_visitor_arrived` raises sentences written for a person, and the
/// console shows the database's own `message` for every one of them. Two arrive
/// as `check_violation` -- "Only a visit booked in the app can be marked
/// arrived" and "That visitor has already been marked arrived", the latter a
/// double tap from two desks -- and [mapError] already passes those through
/// as they are written.
///
/// The third, "You cannot change a visitor logged at another branch", arrives
/// as `42501`, and [mapError] replaces every `42501` with one generic refusal.
/// Here the sentence is the answer, so it is kept: still a
/// [FailureKind.refused] -- the screen styles it as a refusal and offers no
/// retry -- carrying the database's own words.
AppFailure markVisitorArrivedFailure(Object error, [StackTrace? stackTrace]) {
  if (error is PostgrestException &&
      error.code == '42501' &&
      error.message.trim().isNotEmpty) {
    return AppFailure(
      FailureKind.refused,
      error.message,
      cause: error,
      code: error.code,
    );
  }
  return mapError(error, stackTrace);
}

/// Reads and writes `public.visitors`.
///
/// **RLS is the tenant boundary, not this class.** Read is org-wide by policy
/// -- someone who enquired at one branch and walks into another must be
/// found, not logged twice -- and writes are branch-scoped by policy to the
/// branches the signed-in staff member works at. This repository therefore
/// never adds an `org_id` filter: a query that returned the right rows only
/// because of a client-side filter would be a policy bug to fix upstream
/// (CLAUDE.md, PLANNING.md §3). The `branch_id` filter in [listVisitors] is
/// the branch switcher narrowing what is shown, and nothing more.
///
/// Every method funnels its errors through [mapError] and rethrows the
/// [AppFailure]. Nothing is caught and discarded: a `42501` refusal -- staff
/// editing a visitor logged at a branch they do not cover -- must reach the
/// screen, because the alternative is the console bug of 2026-09-07 where a
/// refusal looked exactly like success.
class VisitorsRepository {
  const VisitorsRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'visitors';

  /// Numbers per hint lookup: each one is a `phone.ilike` clause in a URL.
  static const _hintChunk = 20;

  /// The log, newest visit first.
  ///
  /// Branch and plan names are resolved by the caller from the lists it
  /// already holds rather than through an embed, exactly as the console does
  /// it: two composite foreign keys point at the same rows, and the join hint
  /// is a worse thing to maintain than a map.
  Future<VisitorPage> listVisitors(VisitorListFilter filter) async {
    try {
      var request = _client.from(_table).select();

      final branchIds = filter.branchIds;
      if (branchIds != null) {
        request = request.inFilter('branch_id', branchIds);
      }

      final status = filter.status;
      if (status != null) {
        // `open` expands to two statuses, so even the single-status case goes
        // through `in` -- one code path, and it matches `visitors_open_idx`.
        request = request.inFilter('status', status.toDb());
      }

      final kind = filter.kind;
      if (kind != null) {
        request = request.eq('kind', kind.toDb());
      }

      final source = filter.source;
      if (source != null) {
        request = request.eq('source', source);
      }

      final visitedFrom = filter.visitedFrom;
      if (visitedFrom != null) {
        request = request.gte('visited_on', plainDateToWire(visitedFrom));
      }
      final visitedTo = filter.visitedTo;
      if (visitedTo != null) {
        request = request.lte('visited_on', plainDateToWire(visitedTo));
      }

      final search = visitorSearchFilter(filter.query);
      if (search != null) {
        request = request.or(search);
      }

      final from = (filter.page - 1) * filter.pageSize;
      PostgrestTransformBuilder<PostgrestList> ordered = request;
      for (final key in visitorSortKeys(source: source, sort: filter.sort)) {
        ordered = ordered.order(
          key.column,
          ascending: key.ascending,
          nullsFirst: key.nullsFirst,
        );
      }
      final response = await ordered
          .range(from, from + filter.pageSize - 1)
          .count(CountOption.exact);

      return VisitorPage(
        rows: response.data
            .map((row) => Visitor.fromJson(row))
            .toList(growable: false),
        total: response.count,
        page: filter.page,
        pageSize: filter.pageSize,
      );
    } catch (error, stackTrace) {
      throw mapError(error, stackTrace);
    }
  }

  /// One visitor by primary key, or `null` if the row does not exist -- or if
  /// RLS hides it, which is indistinguishable by design.
  Future<Visitor?> getVisitor(String visitorId) async {
    try {
      final row = await _client
          .from(_table)
          .select()
          .eq('id', visitorId)
          .maybeSingle();
      if (row == null) {
        return null;
      }
      return Visitor.fromJson(row);
    } catch (error, stackTrace) {
      throw mapError(error, stackTrace);
    }
  }

  /// The name on a log entry that already has this number, or `null`.
  ///
  /// Org-wide (RLS), every status and source, as the console asks it.
  /// [excludingId] keeps an edit from finding the row being edited.
  Future<String?> findVisitorByPhone(String phone, {String? excludingId}) {
    return guardFailures(() async {
      var request = _client
          .from(_table)
          .select('full_name')
          .inFilter('phone', visitorPhoneSpellings(phone));
      if (excludingId != null) {
        request = request.neq('id', excludingId);
      }
      final row = await request.limit(1).maybeSingle();
      return row?['full_name'] as String?;
    });
  }

  /// Logs a walk-in and returns its id.
  ///
  /// The id is what the caller needs next: the walk-in flow registers the
  /// member and then calls [convertVisitor] with both ids.
  ///
  /// [branchId] must be a branch the staff member works at -- the insert
  /// policy's `has_branch_access(branch_id)` decides that, and refusing here
  /// in Dart would only duplicate it less reliably.
  Future<String> insertVisitor({
    required String orgId,
    required String branchId,
    required String fullName,
    required String phone,
    VisitorKind kind = VisitorKind.enquiry,
    DateTime? visitedOn,
    String? note,
    String? interestedPlanId,
  }) async {
    try {
      final row = await _client
          .from(_table)
          .insert(
            visitorInsertValues(
              orgId: orgId,
              branchId: branchId,
              fullName: fullName,
              phone: phone,
              kind: kind,
              visitedOn: visitedOn,
              note: note,
              interestedPlanId: interestedPlanId,
            ),
          )
          .select('id')
          .single();
      return row['id'] as String;
    } catch (error, stackTrace) {
      throw mapError(error, stackTrace);
    }
  }

  /// Edits an existing visitor. Every parameter defaults to
  /// [visitorFieldUnchanged]; passing `null` to a nullable one clears it.
  ///
  /// `status` accepts `new`, `contacted` and `lost`. It cannot be used to
  /// convert -- see [visitorUpdateValues] for why, and [convertVisitor] for
  /// the write that does it.
  ///
  /// The update policy is branch-scoped, so editing a visitor logged at
  /// another branch comes back as a `42501` and surfaces as
  /// [FailureKind.refused]. That is a real answer for the desk, not an error
  /// to swallow.
  Future<void> updateVisitor(
    String visitorId, {
    Object? fullName = visitorFieldUnchanged,
    Object? phone = visitorFieldUnchanged,
    Object? kind = visitorFieldUnchanged,
    Object? visitedOn = visitorFieldUnchanged,
    Object? note = visitorFieldUnchanged,
    Object? interestedPlanId = visitorFieldUnchanged,
    Object? status = visitorFieldUnchanged,
  }) async {
    try {
      final values = visitorUpdateValues(
        fullName: fullName,
        phone: phone,
        kind: kind,
        visitedOn: visitedOn,
        note: note,
        interestedPlanId: interestedPlanId,
        status: status,
      );
      if (values.isEmpty) {
        // Nothing was passed. Sending an empty patch would still bump
        // `updated_at` through the trigger and write an audit row for a
        // change nobody made.
        return;
      }
      await _client.from(_table).update(values).eq('id', visitorId);
    } catch (error, stackTrace) {
      throw mapError(error, stackTrace);
    }
  }

  /// Deletes a visitor. Owners only, by policy: nothing financial hangs off a
  /// visitor so no trail is destroyed, but it is still someone else's record
  /// of a conversation. Anyone else gets a `42501`.
  Future<void> deleteVisitor(String visitorId) async {
    try {
      await _client.from(_table).delete().eq('id', visitorId);
    } catch (error, stackTrace) {
      throw mapError(error, stackTrace);
    }
  }

  /// Marks a visitor as the member they became.
  ///
  /// Called after the member already exists -- `register_member` returns the
  /// id this takes. A failure here does not undo the registration: the member
  /// is real either way, and the worst case is a visitor row still sitting in
  /// the callback list, which is visible and fixable. The reverse (a
  /// conversion recorded against a member that was never created) is not.
  ///
  /// This is the one write that must move `status`, `converted_member_id` and
  /// `converted_at` together, which is why it is an RPC and not an update:
  /// `visitors_converted_shape` rejects any two of the three
  /// (`20260908110100_visitors.sql`). The RPC is `security invoker`, so the
  /// same branch-scoped update policy still applies -- converting a visitor
  /// logged at another branch raises `insufficient_privilege` and arrives as
  /// [FailureKind.refused]. An already-converted visitor raises
  /// `check_violation` with a sentence written for a person, which
  /// [mapError] passes through unaltered.
  Future<void> convertVisitor(String visitorId, String memberId) async {
    try {
      await _client.rpc<void>(
        'convert_visitor',
        params: <String, dynamic>{
          'p_visitor_id': visitorId,
          'p_member_id': memberId,
        },
      );
    } catch (error, stackTrace) {
      throw mapError(error, stackTrace);
    }
  }

  /// How many app bookings nobody has acted on yet -- the Visitors badge:
  /// `source = 'app' and status = 'new'` ("not yet actioned"). Mirrors
  /// `countNewAppBookings` in the console.
  ///
  /// [branchIds] is the shell's branch scope (`null` = every branch RLS
  /// allows), so the count agrees with the list it points at. A head-only
  /// count: it moves no rows.
  Future<int> countNewAppBookings([List<String>? branchIds]) {
    return guardFailures(() async {
      var request = _client
          .from(_table)
          .count(CountOption.exact)
          .eq('source', kVisitorSourceApp)
          .eq('status', VisitorStatus.isNew.toDb());
      if (branchIds != null) {
        request = request.inFilter('branch_id', branchIds);
      }
      return request;
    });
  }

  /// The desk taps Arrived when someone who booked in the app walks in.
  ///
  /// The RPC dates the visit today, moves `new` to `contacted` and sends the
  /// welcome SMS if the gym's rule is on -- the first text this person ever
  /// gets. It refuses anything but an app booking not yet marked arrived, in a
  /// sentence worth showing; see [markVisitorArrivedFailure] for how each one
  /// reaches the screen.
  Future<void> markVisitorArrived(String visitorId) async {
    try {
      await _client.rpc<void>(
        'mark_visitor_arrived',
        params: <String, dynamic>{'p_visitor_id': visitorId},
      );
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        markVisitorArrivedFailure(error, stackTrace),
        stackTrace,
      );
    }
  }

  /// Hints for the app bookings in [rows], keyed by visitor id (other rows get
  /// no entry). Mirrors `listAppBookingHints` in the console.
  ///
  /// Both lookups run as the signed-in staff member, so RLS decides what they
  /// may see: a member of another branch the caller cannot read is no hint.
  /// The database narrows with a loose pattern per number, then [appBookingHints]
  /// normalises each candidate and compares exactly.
  ///
  /// **The one place in this class that swallows an error, on purpose** -- the
  /// console does the same and says why: a failed lookup returns no hints
  /// rather than taking the visitor list down. They are a courtesy; the list is
  /// the work, and the list's own query reports a refusal or an expired
  /// session loudly. Nothing a person acts on is decided from a hint.
  Future<Map<String, AppBookingHint>> listAppBookingHints(
    List<Visitor> rows,
  ) async {
    final phones = <String>{
      for (final row in rows)
        if (row.isAppBooking) ?normaliseMsisdn(row.phone),
    }.toList(growable: false);
    if (phones.isEmpty) {
      return const <String, AppBookingHint>{};
    }

    try {
      final lookups = <Future<(List<dynamic>, List<dynamic>)>>[];
      for (var at = 0; at < phones.length; at += _hintChunk) {
        final filter = phones
            .skip(at)
            .take(_hintChunk)
            .map((phone) => 'phone.ilike.${looseMsisdnPattern(phone)}')
            .join(',');
        lookups.add(
          (
            _client.from('members').select('id, member_code, phone').or(filter),
            _client
                .from(_table)
                .select('id, phone, created_at, source, arrived_at')
                .or(filter),
          ).wait,
        );
      }

      final members = <HintMemberRow>[];
      final others = <HintVisitorRow>[];
      for (final (memberRows, visitorRows) in await Future.wait(lookups)) {
        for (final row in memberRows.cast<Map<String, dynamic>>()) {
          members.add((
            id: row['id'] as String,
            memberCode: row['member_code'] as String,
            phone: row['phone'] as String,
          ));
        }
        for (final row in visitorRows.cast<Map<String, dynamic>>()) {
          final arrivedAt = row['arrived_at'] as String?;
          others.add((
            id: row['id'] as String,
            phone: row['phone'] as String,
            createdAt: DateTime.parse(row['created_at'] as String),
            source: row['source'] as String,
            arrivedAt: arrivedAt == null ? null : DateTime.parse(arrivedAt),
          ));
        }
      }

      return appBookingHints(rows: rows, members: members, others: others);
    } catch (_) {
      return const <String, AppBookingHint>{};
    }
  }
}

@riverpod
VisitorsRepository visitorsRepository(Ref ref) {
  return VisitorsRepository(ref.watch(supabaseClientProvider));
}
