// A staff member's own clock-ins. Mirrors
// `logfitness_saas/lib/db/staff-attendance.ts` (`listStaffAttendance`,
// `getStaffAttendanceSummary`).
//
// Both are security invoker reads, so RLS decides what the caller may see:
// owners everything, managers their branches. A manager asking about someone
// at another branch gets zeros and no rows, not an error. `branchIds` narrows
// the list the way every other screen does; it is not the permission.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/data/staff/staff_attendance.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'staff_attendance_repository.g.dart';

class StaffAttendanceRepository {
  const StaffAttendanceRepository(this._client);

  final SupabaseClient _client;

  /// Their shifts, newest first, one page at a time.
  Future<StaffShiftPage> listStaffAttendance(
    String staffId, {
    DateTime? on,
    DateTime? to,
    List<String>? branchIds,
    int page = 1,
    int pageSize = 25,
  }) {
    return guardFailures(() async {
      PostgrestFilterBuilder<PostgrestList> request = _client
          .from('staff_attendance_detail')
          .select('*')
          .eq('staff_id', staffId);
      if (branchIds != null) request = request.inFilter('branch_id', branchIds);
      if (on != null) request = request.gte('attended_on', plainDateToWire(on));
      if (to != null) request = request.lte('attended_on', plainDateToWire(to));

      final int from = (page - 1) * pageSize;
      final PostgrestResponse<PostgrestList> response = await request
          .order('clocked_in_at', ascending: false)
          // A unique last sort key, or the boundary between pages is undefined.
          .order('id', ascending: false)
          .range(from, from + pageSize - 1)
          .count(CountOption.exact);

      return StaffShiftPage(
        rows: response.data.map(StaffShift.fromJson).toList(growable: false),
        total: response.count,
        page: page,
        pageSize: pageSize,
      );
    });
  }

  /// Last clock-in, whether they are on shift, and days / minutes worked in
  /// a window. `null` when the function returns no row.
  Future<StaffAttendanceSummary?> getStaffAttendanceSummary(
    String staffId, {
    DateTime? from,
    DateTime? to,
  }) {
    return guardFailures(() async {
      final List<dynamic> rows = await _client.rpc<List<dynamic>>(
        'staff_attendance_summary',
        params: rpcParams(<String, dynamic>{
          'p_staff_id': staffId,
          'p_from': from == null ? null : plainDateToWire(from),
          'p_to': to == null ? null : plainDateToWire(to),
        }),
      );
      if (rows.isEmpty) return null;
      return StaffAttendanceSummary.fromJson(
        Map<String, dynamic>.from(rows.first as Map<dynamic, dynamic>),
      );
    });
  }
}

@riverpod
StaffAttendanceRepository staffAttendanceRepository(Ref ref) {
  return StaffAttendanceRepository(ref.watch(supabaseClientProvider));
}
