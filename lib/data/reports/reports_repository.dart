// The report reads, mirroring the console's `lib/db/reports.ts`,
// `reports-overview.ts`, `attendance-visits.ts` and `trainer-utilization.ts`.
//
// Every function is `security invoker`, so RLS bounds the rows. `branchIds` is
// the branch switcher: null means "every branch the policy allows".
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// The API returns at most this many rows per request.
const int _page = 1000;

class ReportsRepository {
  const ReportsRepository(this._client);

  final SupabaseClient _client;

  Future<ReportsOverview> overview({List<String>? branchIds}) {
    return guardFailures(() async {
      final Json data = await _client.rpc<Json>(
        'reports_overview',
        params: rpcParams(<String, dynamic>{'p_branch_ids': branchIds}),
      );
      return ReportsOverview.fromJson(data);
    });
  }

  Future<List<RevenueRow>> revenue({
    required DateTime from,
    required DateTime to,
    required String groupBy,
    List<String>? branchIds,
  }) => _all(
    'revenue_report',
    _window(from, to, branchIds, groupBy),
    RevenueRow.fromJson,
  );

  Future<List<MovementRow>> movement({
    required DateTime from,
    required DateTime to,
    required String groupBy,
    List<String>? branchIds,
  }) => _all(
    'membership_movement',
    _window(from, to, branchIds, groupBy),
    MovementRow.fromJson,
  );

  Future<List<AttendanceTrendRow>> attendanceTrend({
    required DateTime from,
    required DateTime to,
    required String groupBy,
    List<String>? branchIds,
  }) => _all(
    'attendance_trend',
    _window(from, to, branchIds, groupBy),
    AttendanceTrendRow.fromJson,
  );

  /// Every visit in the range: `attendance_trend` cannot answer "what time of
  /// day" or "how many different people over the whole period".
  Future<List<Visit>> visits({
    required DateTime from,
    required DateTime to,
    List<String>? branchIds,
  }) {
    return guardFailures(() async {
      final List<Visit> out = <Visit>[];
      for (int start = 0; ; start += _page) {
        var request = _client
            .from('attendance')
            .select('member_id, checked_in_at, attended_on')
            .gte('attended_on', plainDateToWire(from))
            .lte('attended_on', plainDateToWire(to));
        if (branchIds != null) {
          request = request.inFilter('branch_id', branchIds);
        }
        // A unique last key, or rows repeat or go missing between pages.
        final PostgrestList rows = await request
            .order('checked_in_at', ascending: true)
            .order('id', ascending: true)
            .range(start, start + _page - 1);
        out.addAll(rows.map(Visit.fromJson));
        if (rows.length < _page) return out;
      }
    });
  }

  Future<List<PlanMixRow>> planMix({List<String>? branchIds}) => _all(
    'plan_mix',
    rpcParams(<String, dynamic>{'p_branch_ids': branchIds}),
    PlanMixRow.fromJson,
  );

  Future<List<AbsentRow>> absent({
    required int minDays,
    List<String>? branchIds,
  }) => _all(
    'absent_members',
    rpcParams(<String, dynamic>{
      'p_branch_ids': branchIds,
      'p_min_days': minDays,
    }),
    AbsentRow.fromJson,
  );

  Future<List<TrainerRow>> trainerUtilization({
    required DateTime from,
    required DateTime to,
    List<String>? branchIds,
  }) => _all(
    'trainer_utilization',
    _window(from, to, branchIds, null),
    TrainerRow.fromJson,
  );

  Map<String, dynamic> _window(
    DateTime from,
    DateTime to,
    List<String>? branchIds,
    String? groupBy,
  ) => rpcParams(<String, dynamic>{
    'p_branch_ids': branchIds,
    'p_from': plainDateToWire(from),
    'p_to': plainDateToWire(to),
    'p_group_by': groupBy,
  });

  /// A set-returning function read to its end, a page at a time, so a long
  /// range is never silently cut at the API's row limit.
  Future<List<T>> _all<T>(
    String function,
    Map<String, dynamic> params,
    T Function(Json) parse,
  ) {
    return guardFailures(() async {
      final List<T> out = <T>[];
      for (int start = 0; ; start += _page) {
        final List<dynamic> rows = await _client
            .rpc<List<dynamic>>(function, params: params)
            .range(start, start + _page - 1);
        out.addAll(rows.map((dynamic row) => parse(row as Json)));
        if (rows.length < _page) return out;
      }
    });
  }
}

final Provider<ReportsRepository> reportsRepositoryProvider =
    Provider<ReportsRepository>(
      (Ref ref) => ReportsRepository(ref.watch(supabaseClientProvider)),
    );
