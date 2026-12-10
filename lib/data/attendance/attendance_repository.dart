// Attendance: who came in, when, and who is still inside.
//
// Mirrors `logfitness_saas/lib/db/attendance.ts` function for function. The
// reads go against the `attendance_detail` view rather than the `attendance`
// table, because every screen that lists a visit also wants the member's name
// and the branch's, and joining per row is how a check-in log becomes slow at
// exactly the moment a queue forms at the counter.
//
// RLS is the tenant boundary; no client-side `org_id` filter appears here.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/attendance/attendance_rpc_results.dart';
import 'package:logfitness_flutter/data/attendance/in_gym_row.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'attendance_repository.g.dart';

/// Where the next page of the log starts: the row the previous page ended on.
///
/// The log is read newest first, ordered by `(checked_in_at, id)` -- `id` is
/// there because two people can be checked in at the same instant, and a
/// paged list needs a unique last sort key or the boundary between pages is
/// undefined. A cursor is that pair, so the next page is "everything strictly
/// older than this row" rather than "skip N rows". That is the difference
/// that matters on a screen showing today: new check-ins land at the top
/// while someone is reading further down, and an offset would slide every
/// later page by however many arrived, repeating rows at the seam.
class AttendanceCursor {
  const AttendanceCursor({required this.checkedInAt, required this.id});

  final DateTime checkedInAt;
  final String id;
}

/// The `or(...)` filter that continues the log after [cursor].
///
/// Strictly older, with `id` breaking a tie on the same instant -- the
/// two-column form of `(checked_in_at, id) < (cursor)`, which PostgREST has no
/// single operator for. The instant is written in UTC with the precision the
/// row carries (Dart keeps microseconds, as Postgres does), so the equality
/// leg matches the row it came from exactly.
String attendanceAfter(AttendanceCursor cursor) {
  final String at = cursor.checkedInAt.toUtc().toIso8601String();
  return 'checked_in_at.lt.$at,and(checked_in_at.eq.$at,id.lt.${cursor.id})';
}

/// Which `attended_on` filter a window of days means, mirroring the console's
/// `listAttendance`: one day is an equality, two different days an inclusive
/// range, and nothing at all is no filter.
///
/// `attended_on` is a `date`, the gym's own calendar day. Sending an instant
/// would ask for the wrong day either side of midnight, so these are wire
/// dates.
class AttendanceDayWindow {
  const AttendanceDayWindow({this.eq, this.gte, this.lte});

  final String? eq;
  final String? gte;
  final String? lte;
}

AttendanceDayWindow attendanceDayWindow(DateTime? on, DateTime? to) {
  if (on == null) {
    return const AttendanceDayWindow();
  }
  final String from = plainDateToWire(on);
  if (to != null && plainDateToWire(to) != from) {
    return AttendanceDayWindow(gte: from, lte: plainDateToWire(to));
  }
  return AttendanceDayWindow(eq: from);
}

/// One page of the attendance log.
class AttendanceLogResult {
  const AttendanceLogResult({
    required this.rows,
    required this.total,
    required this.hasMore,
  });

  final List<AttendanceDetail> rows;

  /// How many visits match the filter in all -- the true number, not how many
  /// have been loaded. Only the first page is asked for it: counting "older
  /// than this row" on a later page would count something else.
  final int? total;

  /// Whether a row older than the last one here exists.
  final bool hasMore;

  /// Where the next page starts, or null when there is no next page -- or the
  /// last row has no instant to continue from, which no real row lacks.
  AttendanceCursor? get next {
    if (!hasMore || rows.isEmpty) {
      return null;
    }
    final AttendanceDetail last = rows.last;
    final DateTime? at = last.checkedInAt;
    return at == null ? null : AttendanceCursor(checkedInAt: at, id: last.id);
  }
}

class AttendanceRepository {
  const AttendanceRepository(this._client);

  final SupabaseClient _client;

  static const _detail = 'attendance_detail';

  /// A member's own visits, newest first. Mirrors `listAttendanceForMember`.
  Future<List<AttendanceDetail>> listForMember(
    String memberId, {
    int limit = 60,
  }) {
    return guardFailures(() async {
      final rows = await _client
          .from(_detail)
          .select('*')
          .eq('member_id', memberId)
          .order('checked_in_at', ascending: false)
          .limit(limit);
      return _map(rows);
    });
  }

  /// The attendance log behind Check-in's History and a member's Attendance tab.
  /// Mirrors the console's `listAttendance`: the same filters, the same
  /// newest-first order, the same `attendance_detail` view.
  ///
  /// Paged by keyset rather than the console's page numbers -- see
  /// [AttendanceCursor]. Pass [after] the previous page's [AttendanceLogResult.next]
  /// to continue; leave it out for the first page, which is also the only one
  /// that carries a [AttendanceLogResult.total].
  ///
  /// [branchId] wins over [branchIds] when both are given, as in the console.
  /// [on] with a different [to] is an inclusive window; [on] alone is one day.
  Future<AttendanceLogResult> listAttendance({
    String? memberId,
    String? branchId,
    List<String>? branchIds,
    DateTime? on,
    DateTime? to,
    AttendanceCursor? after,
    int pageSize = 50,
  }) {
    return guardFailures(() async {
      PostgrestFilterBuilder<PostgrestList> request = _client
          .from(_detail)
          .select('*');

      if (memberId != null) {
        request = request.eq('member_id', memberId);
      }
      if (branchId != null) {
        request = request.eq('branch_id', branchId);
      } else if (branchIds != null) {
        request = request.inFilter('branch_id', branchIds);
      }
      final AttendanceDayWindow window = attendanceDayWindow(on, to);
      if (window.eq != null) {
        request = request.eq('attended_on', window.eq!);
      }
      if (window.gte != null) {
        request = request.gte('attended_on', window.gte!);
      }
      if (window.lte != null) {
        request = request.lte('attended_on', window.lte!);
      }
      if (after != null) {
        request = request.or(attendanceAfter(after));
      }

      // One row more than the page, to learn whether there is another page
      // without a second query.
      final PostgrestTransformBuilder<PostgrestList> ordered = request
          .order('checked_in_at', ascending: false)
          // Two people can be checked in at the same instant, and a paged list
          // needs a unique last sort key or the boundary between pages is
          // undefined. The console orders by id for the same reason.
          .order('id', ascending: false)
          .limit(pageSize + 1);

      final List<AttendanceDetail> fetched;
      int? total;
      if (after == null) {
        final PostgrestResponse<PostgrestList> response = await ordered.count(
          CountOption.exact,
        );
        fetched = _map(response.data);
        total = response.count;
      } else {
        fetched = _map(await ordered);
      }

      final bool hasMore = fetched.length > pageSize;
      return AttendanceLogResult(
        rows: hasMore ? fetched.sublist(0, pageSize) : fetched,
        total: total,
        hasMore: hasMore,
      );
    });
  }

  /// Who is in the building right now, newest arrival first. Mirrors
  /// `inGymNow`.
  ///
  /// [branchIds] null means "do not filter": RLS bounds the answer. Pass the
  /// scope's `effectiveBranchIds`.
  Future<List<InGymRow>> inGymNow({List<String>? branchIds}) {
    return guardFailures(() async {
      final rows = await _client.rpc<dynamic>(
        'in_gym_now',
        params: rpcParams(<String, dynamic>{'p_branch_ids': branchIds}),
      );
      return (rows as List<dynamic>? ?? const <dynamic>[])
          .map((row) => InGymRow.fromJson(row as Map<String, dynamic>))
          .toList(growable: false);
    });
  }

  /// Records a visit.
  ///
  /// `check_in_member` snapshots the membership status, the dues and the days
  /// to expiry as they are at this moment. That snapshot is the point: a log
  /// that recomputed them later would show someone who was expired at the door
  /// as active once they renewed.
  ///
  /// [override] is how a desk lets in a member the rules would refuse, and
  /// [overrideReason] is what makes that decision auditable rather than
  /// invisible.
  Future<CheckInResult> checkInMember({
    required String memberId,
    required String branchId,
    AttendanceMethod method = AttendanceMethod.manual,
    bool override = false,
    String? overrideReason,
    String? notes,
  }) {
    return guardFailures(() async {
      final result = await _client.rpc<dynamic>(
        'check_in_member',
        params: rpcParams(<String, dynamic>{
          'p_member_id': memberId,
          'p_branch_id': branchId,
          'p_method': method.toDb(),
          'p_override': override,
          'p_override_reason': overrideReason,
          'p_notes': notes,
        }),
      );
      return CheckInResult.fromJson(
        Map<String, dynamic>.from(result as Map<dynamic, dynamic>),
      );
    });
  }

  /// Checks a member's QR token.
  ///
  /// Staff-only upstream (`20260905150400_only_staff_verify_qr_tokens.sql`):
  /// a member's app can mint a token but cannot verify one, so a member
  /// cannot check themselves in by scanning their own screen.
  ///
  /// Verifying does **not** check anyone in. It says who the token belongs to;
  /// `checkInMember` is still what records the visit, and the desk still sees
  /// the banner and the dues before it does.
  Future<QrVerifyResult> verifyQrToken(String token) {
    return guardFailures(() async {
      final result = await _client.rpc<dynamic>(
        'verify_qr_token',
        params: <String, dynamic>{'p_token': token},
      );
      return QrVerifyResult.fromJson(
        Map<String, dynamic>.from(result as Map<dynamic, dynamic>),
      );
    });
  }

  /// Closes an open visit. Mirrors `checkOutMember`.
  ///
  /// A visit someone else already closed comes back `ok: false`, not thrown.
  Future<CheckOutResult> checkOutMember(String attendanceId) {
    return guardFailures(() async {
      final result = await _client.rpc<dynamic>(
        'check_out_member',
        params: <String, dynamic>{'p_attendance_id': attendanceId},
      );
      return CheckOutResult.fromJson(
        Map<String, dynamic>.from(result as Map<dynamic, dynamic>),
      );
    });
  }

  static List<AttendanceDetail> _map(dynamic rows) {
    return (rows as List<dynamic>? ?? const <dynamic>[])
        .map((row) => AttendanceDetail.fromJson(row as Map<String, dynamic>))
        .toList(growable: false);
  }
}

@riverpod
AttendanceRepository attendanceRepository(Ref ref) {
  return AttendanceRepository(ref.watch(supabaseClientProvider));
}

/// A member's visit history, for the member detail screen's attendance tab.
@riverpod
Future<List<AttendanceDetail>> memberAttendance(Ref ref, String memberId) {
  return ref.watch(attendanceRepositoryProvider).listForMember(memberId);
}
