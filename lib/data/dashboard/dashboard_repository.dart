// The console's dashboard reads, one for one: `org_snapshot`,
// `dashboard_today`, `reports_overview`, and the two short lists behind
// "Latest activity".
//
// RLS is the tenant boundary. [branchIds] is the branch picker, not a
// permission: null means every branch RLS already allows.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Snapshot;

import 'package:logfitness_flutter/data/dashboard/dashboard_models.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

class DashboardRepository {
  const DashboardRepository(this._client);

  final SupabaseClient _client;

  Future<dynamic> _rpc(String name, List<String>? branchIds) => _client
      .rpc<dynamic>(name, params: rpcParams({'p_branch_ids': branchIds}));

  Future<Snapshot> snapshot(List<String>? branchIds) => guardFailures(() async {
    final dynamic rows = await _rpc('org_snapshot', branchIds);
    return Snapshot(<SnapshotRow>[
      for (final dynamic row in rows as List<dynamic>)
        SnapshotRow.fromJson(Map<String, dynamic>.from(row as Map)),
    ]);
  });

  /// Null for a session with no organisation on it.
  Future<DashboardToday?> today(List<String>? branchIds) =>
      guardFailures(() async {
        final dynamic json = await _rpc('dashboard_today', branchIds);
        return json == null
            ? null
            : DashboardToday.fromJson(Map<String, dynamic>.from(json as Map));
      });

  Future<ReportsOverview?> overview(List<String>? branchIds) =>
      guardFailures(() async {
        final dynamic json = await _rpc('reports_overview', branchIds);
        return json == null
            ? null
            : ReportsOverview.fromJson(Map<String, dynamic>.from(json as Map));
      });

  Future<List<ActivityEntry>> latestActivity(List<String>? branchIds) =>
      guardFailures(() async {
        // The embeds name the relation as well as the key: the key alone also
        // resolves to the overview view. Twice the payment rows, because some
        // fold into their sale.
        PostgrestFilterBuilder<PostgrestList> payments = _client
            .from('payments')
            .select(
              'id, member_id, membership_id, amount_paisa, method, kind, '
              'paid_at, member:members!payments_member_fkey(full_name)',
            );
        PostgrestFilterBuilder<PostgrestList> sales = _client
            .from('memberships')
            .select(
              'id, member_id, plan_name, price_paisa, discount_paisa, '
              'previous_membership_id, created_at, '
              'member:members!memberships_member_fkey(full_name)',
            )
            .isFilter('cancelled_at', null);
        if (branchIds != null) {
          payments = payments.inFilter('branch_id', branchIds);
          sales = sales.inFilter('branch_id', branchIds);
        }
        final (PostgrestList paid, PostgrestList sold) = await (
          payments
              .order('paid_at', ascending: false)
              .order('id', ascending: false)
              .limit(kActivityRows * 2),
          sales
              .order('created_at', ascending: false)
              .order('id', ascending: false)
              .limit(kActivityRows),
        ).wait;
        return mergeActivity(
          paid.map(RecentPayment.fromJson).toList(),
          sold.map(RecentSale.fromJson).toList(),
        );
      });
}

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => DashboardRepository(ref.watch(supabaseClientProvider)),
);
