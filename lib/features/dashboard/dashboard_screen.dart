// The console's home page (`app/(app)/page.tsx`) on a phone: today's money
// and check-ins, expiries and dues first; then who to act on; then, for those
// with reports, the month, the hours and the latest activity.
//
// Every panel reads for itself, so one that fails says so where it stands and
// leaves the rest on screen.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/dashboard/dashboard_models.dart';
import 'package:logfitness_flutter/data/members/member_list_query.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_request.dart';
import 'package:logfitness_flutter/data/requests/renewal_request.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/common/list_kit.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/dashboard/dashboard_charts.dart';
import 'package:logfitness_flutter/features/dashboard/dashboard_do_today.dart';
import 'package:logfitness_flutter/features/dashboard/dashboard_navigation.dart';
import 'package:logfitness_flutter/features/dashboard/dashboard_providers.dart';
import 'package:logfitness_flutter/features/payments/payment_formatting.dart'
    show paymentMethodLabel;
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

/// The `StaffDestination.id` the shell must register this screen under.
const String dashboardDestinationId = 'dashboard';

/// Nothing from the previous branch is shown under the new one's name.
bool _waiting(AsyncValue<Object?> value) =>
    value.isReloading || (!value.hasValue && !value.hasError);

T? _data<T extends Object>(AsyncValue<T?> value) =>
    _waiting(value) ? null : value.value;

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // A phone left on the counter overnight must not show yesterday as today.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted &&
            ref.read(activeStaffDestinationProvider) ==
                dashboardDestinationId) {
          _invalidate();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _invalidate() {
    ref.invalidate(dashboardSnapshotProvider);
    ref.invalidate(dashboardTodayProvider);
    ref.invalidate(dashboardOverviewProvider);
    ref.invalidate(dashboardActivityProvider);
    refreshMemberRequests(ref);
  }

  Future<void> _refresh() async {
    _invalidate();
    final DashboardAccess access = ref.read(dashboardAccessProvider);
    // A failure is rendered by its panel; the spinner only waits.
    await Future.wait(<Future<Object?>>[
      ref.read(dashboardSnapshotProvider.future),
      ref.read(dashboardTodayProvider.future),
      ref.read(dashboardOverviewProvider.future),
      if (access.reports) ref.read(dashboardActivityProvider.future),
    ]).then((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    // The shell keeps this mounted: coming back is when it is next read.
    ref.listen<bool>(
      activeStaffDestinationProvider.select(
        (String id) => id == dashboardDestinationId,
      ),
      (bool? was, bool now) {
        if (now && was == false) _invalidate();
      },
    );

    final DashboardAccess access = ref.watch(dashboardAccessProvider);
    final AsyncValue<Snapshot> snapshot = ref.watch(dashboardSnapshotProvider);
    final AsyncValue<DashboardToday?> today = ref.watch(dashboardTodayProvider);
    final AsyncValue<ReportsOverview?> overview = ref.watch(
      dashboardOverviewProvider,
    );

    // The three headline reads share one error card.
    final AsyncValue<Object?>? failed = <AsyncValue<Object?>>[
      snapshot,
      today,
      overview,
    ].where((v) => v.hasError && !_waiting(v)).firstOrNull;

    final DashboardToday? day = _data(today);
    final List<SnapshotRow> branches =
        _data(snapshot)?.branches ?? const <SnapshotRow>[];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            Brand.spaceSm,
            Brand.spaceMd,
            kListBottomPadding,
          ),
          children: <Widget>[
            if (failed != null) ...<Widget>[
              _failure(failed, () {
                if (snapshot.hasError) {
                  ref.invalidate(dashboardSnapshotProvider);
                }
                if (today.hasError) ref.invalidate(dashboardTodayProvider);
                if (overview.hasError) {
                  ref.invalidate(dashboardOverviewProvider);
                }
              }),
              const SizedBox(height: Brand.spaceSm),
            ],
            _Tiles(
              access: access,
              snapshot: snapshot,
              today: today,
              overview: overview,
            ),
            if (access.members || access.visitors)
              _DoToday(access: access, overview: overview),
            if (access.reports) ...<Widget>[
              if (_waiting(today))
                const SkeletonRows(count: 2, horizontalPadding: 0)
              else if (day != null) ...<Widget>[
                _MonthPanel(data: day),
                _HoursPanel(data: day),
              ],
            ],
            // One branch is not a chain. And no money for a trainer.
            if (branches.length > 1 && !access.compact)
              _Branches(rows: branches),
            if (access.reports) const _Activity(),
          ],
        ),
      ),
    );
  }
}

Widget _failure(AsyncValue<Object?> value, VoidCallback retry) => FailureView(
  failure: mapError(value.error!, value.stackTrace),
  onRetry: retry,
);

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.children,
    this.subtitle,
    this.action,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Brand.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              if (onAction != null)
                TextButton(onPressed: onAction, child: Text(action!)),
            ],
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Brand.spaceSm),
              child: Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}

/// One headline number. A null [value] is still loading; a null [onTap] is a
/// screen this role cannot open.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.id,
    required this.label,
    required this.value,
    this.hint,
    this.alert = false,
    this.onTap,
  });

  final String id;
  final String label;
  final String? value;
  final String? hint;
  final bool alert;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Card(
      key: Key('dashboard-tile-$id'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Brand.spaceSm + Brand.spaceXs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: muted),
              const SizedBox(height: Brand.spaceXs),
              if (value == null)
                Container(
                  height: 28,
                  width: 72,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(Brand.radiusSmall),
                  ),
                )
              else
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value!,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: alert ? scheme.error : null,
                    ),
                  ),
                ),
              if (hint != null) Text(hint!, style: muted),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _pair(Widget a, Widget b) => IntrinsicHeight(
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Expanded(child: a),
      const SizedBox(width: Brand.spaceSm),
      Expanded(child: b),
    ],
  ),
);

class _Tiles extends ConsumerWidget {
  const _Tiles({
    required this.access,
    required this.snapshot,
    required this.today,
    required this.overview,
  });

  final DashboardAccess access;
  final AsyncValue<Snapshot> snapshot;
  final AsyncValue<DashboardToday?> today;
  final AsyncValue<ReportsOverview?> overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SnapshotRow? totals = _data(snapshot)?.totals;
    final DashboardToday? day = _data(today);
    final ReportsOverview? over = _data(overview);
    // Month figures and joined/lost sit behind reports.
    final bool reports = !access.compact && access.reports;

    // A dash once the read has answered with nothing to show.
    String? from(AsyncValue<Object?> source, String? value) =>
        value ?? (_waiting(source) ? null : '—');

    final Expiring? expiring = over?.expiringWithin(7);
    final Widget expiringTile = _Tile(
      id: 'expiring',
      label: 'Expiring in 7 days',
      value: from(
        snapshot,
        totals == null
            ? null
            : '${expiringCount(totals: totals, overview: over, compact: access.compact)}',
      ),
      hint: reports && expiring != null
          ? '${expiring.truncated ? 'Over ' : ''}'
                '${formatMoney(expiring.valuePaisa)} in renewals'
          : null,
      onTap: access.members
          ? () => openMembers(ref, MemberListFilter.expiring)
          : null,
    );

    final Widget activeTile = _Tile(
      id: 'active',
      label: 'Active members',
      value: from(snapshot, totals == null ? null : '${totals.activeMembers}'),
      hint: reports && over != null
          ? '+${over.newThisMonth} new, ${over.lostThisMonth} lost this month'
          : null,
      onTap: access.members
          ? () => openMembers(ref, MemberListFilter.active)
          : null,
    );

    if (access.compact) return _pair(activeTile, expiringTile);

    String? usual;
    if (day != null) {
      final String weekday = weekdayName(day.today);
      usual = day.usualByNow == null || day.usualDay == null
          ? 'No $weekday history yet'
          : '${weekday}s: usually ${day.usualByNow} by now · '
                '${day.usualDay} all day';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _pair(
          _Tile(
            id: 'collected',
            label: 'Collected today',
            value: from(
              snapshot,
              totals == null ? null : formatMoney(totals.collectedTodayPaisa),
            ),
            hint: !reports
                ? 'Net of refunds and reversals'
                : day == null
                ? null
                : '${formatMoney(day.monthSoFarPaisa)} so far this month',
            alert: (totals?.collectedTodayPaisa ?? 0) < 0,
            onTap: access.payments
                ? () => openDestination(ref, 'collection')
                : null,
          ),
          _Tile(
            id: 'check-ins',
            label: 'Check-ins today',
            value: from(
              snapshot,
              totals == null ? null : '${totals.checkInsToday}',
            ),
            hint: usual,
            onTap: access.checkIns
                ? () => openDestination(ref, 'check-in')
                : null,
          ),
        ),
        const SizedBox(height: Brand.spaceSm),
        _pair(
          expiringTile,
          _Tile(
            id: 'dues',
            label: 'Dues outstanding',
            value: from(
              overview,
              over == null ? null : formatMoney(over.duesPaisa),
            ),
            hint: over == null
                ? null
                : over.duesCount > 0
                ? 'Owed by ${plural(over.duesCount, 'member')}'
                : 'No member owes money',
            alert: (over?.duesPaisa ?? 0) > 0,
            onTap: access.payments ? () => openArrears(context) : null,
          ),
        ),
        const SizedBox(height: Brand.spaceSm),
        activeTile,
      ],
    );
  }
}

class _DoToday extends ConsumerWidget {
  const _DoToday({required this.access, required this.overview});

  final DashboardAccess access;
  final AsyncValue<ReportsOverview?> overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<PendingRenewalRequest>>? renewals = access.members
        ? ref.watch(pendingRenewalRequestsProvider)
        : null;
    final AsyncValue<List<PendingPinResetRequest>>? pins = access.members
        ? ref.watch(pendingPinResetRequestsProvider)
        : null;
    final List<AsyncValue<Object?>> reads = <AsyncValue<Object?>>[
      overview,
      ?renewals,
      ?pins,
    ];
    final bool waiting = reads.any(_waiting);
    final List<ContactList> lists = contactLists(
      access: access,
      overview: _data(overview),
      renewals:
          (renewals == null ? null : _data(renewals)) ??
          const <PendingRenewalRequest>[],
      pinResets:
          (pins == null ? null : _data(pins)) ??
          const <PendingPinResetRequest>[],
    );
    // The overview's failure is on the card at the top already.
    final AsyncValue<Object?>? failed = reads
        .skip(1)
        .where((v) => v.hasError && !_waiting(v))
        .firstOrNull;

    return _Section(
      title: 'Do today',
      children: <Widget>[
        for (final ContactList list in lists)
          ListTile(
            key: Key('dashboard-todo-${list.key}'),
            contentPadding: EdgeInsets.zero,
            title: Text(list.title),
            subtitle: Text(list.stake),
            trailing: Text(
              '${list.count}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => ContactListScreen(list: list),
              ),
            ),
          ),
        if (waiting && lists.isEmpty)
          const SkeletonRows(count: 2, horizontalPadding: 0),
        if (failed != null)
          _failure(failed, () => refreshMemberRequests(ref))
        else if (!waiting && lists.isEmpty && !overview.hasError)
          const Text('Nothing to do right now.'),
      ],
    );
  }
}

class _MonthPanel extends StatelessWidget {
  const _MonthPanel({required this.data});

  final DashboardToday data;

  @override
  Widget build(BuildContext context) => _Section(
    title: 'Money this month',
    subtitle: data.monthIsEmpty
        ? 'No money recorded this month or last month.'
        : data.monthSummary(formatMoney),
    children: <Widget>[if (!data.monthIsEmpty) MonthMoneyChart(data: data)],
  );
}

class _HoursPanel extends StatelessWidget {
  const _HoursPanel({required this.data});

  final DashboardToday data;

  @override
  Widget build(BuildContext context) {
    final String weekday = weekdayName(data.today);
    final String count =
        '${plural(data.checkIns, 'check-in')} so far this $weekday.';
    return _Section(
      title: 'Check-ins by hour',
      subtitle: data.usualDay != null
          ? '$count A usual $weekday has ${data.usualByNow ?? 0} by now.'
          : '$count No earlier $weekday to compare yet.',
      children: <Widget>[
        if (data.hourPoints.isNotEmpty)
          HoursChart(data: data, weekday: weekday),
      ],
    );
  }
}

/// The console's branch table as rows. A tap looks at that branch alone.
class _Branches extends ConsumerWidget {
  const _Branches({required this.rows});

  final List<SnapshotRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Section(
    title: 'Branches',
    children: <Widget>[
      for (final SnapshotRow row in rows)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(row.branchName ?? ''),
          subtitle: Text(
            '${row.activeMembers} active · '
            '${plural(row.checkInsToday, 'check-in')} · '
            '${row.expiring7d} expiring\n'
            'Dues ${formatMoney(row.duesPaisa)}',
          ),
          isThreeLine: true,
          trailing: Text(
            formatMoney(row.collectedTodayPaisa),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          onTap: () =>
              ref.read(selectedBranchProvider.notifier).select(row.branchId),
        ),
    ],
  );
}

class _Activity extends ConsumerWidget {
  const _Activity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<ActivityEntry>> activity = ref.watch(
      dashboardActivityProvider,
    );
    final ThemeData theme = Theme.of(context);
    final List<ActivityEntry>? rows = _data(activity);
    final bool payments = ref.watch(dashboardAccessProvider).payments;

    return _Section(
      title: 'Latest activity',
      action: 'All payments',
      onAction: payments ? () => openDestination(ref, 'collection') : null,
      children: <Widget>[
        if (_waiting(activity))
          const SkeletonRows(count: 3, horizontalPadding: 0)
        else if (activity.hasError)
          _failure(activity, () => ref.invalidate(dashboardActivityProvider))
        else if (rows == null || rows.isEmpty)
          const Text('No payments or memberships recorded yet.'),
        for (final ActivityEntry row in rows ?? const <ActivityEntry>[])
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(row.name),
            subtitle: Text(
              <String>[
                ?row.sale,
                if (row.method != null) paymentMethodLabel(row.method!),
                formatDateTime(row.at),
              ].join(' · '),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  '${row.moneyOut ? '−' : ''}${formatMoney(row.amountPaisa)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: row.moneyOut ? theme.colorScheme.error : null,
                  ),
                ),
                Text(row.note, style: theme.textTheme.labelSmall),
              ],
            ),
            onTap: ref.watch(dashboardAccessProvider).members
                ? () => openMember(context, row.memberId)
                : null,
          ),
      ],
    );
  }
}
