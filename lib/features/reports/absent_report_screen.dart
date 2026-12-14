// Absent members: active members who stopped coming, longest absence first.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/reports/report_csv.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/report_providers.dart';
import 'package:logfitness_flutter/features/reports/widgets/call_button.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_charts.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_widgets.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

class AbsentReportScreen extends ConsumerStatefulWidget {
  const AbsentReportScreen({super.key});

  @override
  ConsumerState<AbsentReportScreen> createState() => _AbsentReportScreenState();
}

class _AbsentReportScreenState extends ConsumerState<AbsentReportScreen> {
  int _minDays = absentMinDaysOptions.first;
  String? _band;

  @override
  Widget build(BuildContext context) {
    final BranchScope scope = ref.watch(branchScopeProvider);
    final ReportQuery query = ReportQuery(
      branchIds: scope.effectiveBranchIds,
      minDays: _minDays,
    );
    // Fetched without the band, so the tiles count the whole set.
    final AsyncValue<List<AbsentRow>> data = ref.watch(absentProvider(query));
    final List<AbsentRow>? all = data.hasError ? null : data.value;
    final bool canOpen = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.lookUpMember);

    return ReportScaffold(
      title: 'Absent members',
      description:
          'Active members who have not trained in $_minDays days or more. '
          'Longest absence first — the top of this list is the churn about to '
          'happen. Call them.',
      action: CsvButton(
        export: all == null
            ? null
            : (
                fileName: csvUndatedFileName(
                  'absent',
                  oneBranch: scope.selectedBranchId != null,
                  today: todayInOrgTimezone(),
                ),
                table: () => absentCsv(_filtered(all)),
              ),
      ),
      onRefresh: () => ref.refresh(absentProvider(query).future),
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: reportGutter,
          child: Row(
            spacing: Brand.spaceSm,
            children: <Widget>[
              const Text('Away for at least'),
              for (final int days in absentMinDaysOptions)
                ChoiceChip(
                  key: ValueKey<String>('absent-days-$days'),
                  label: Text('$days days'),
                  selected: _minDays == days,
                  // A longer threshold can strand the selected band.
                  onSelected: (_) => setState(() {
                    _minDays = days;
                    _band = null;
                  }),
                ),
            ],
          ),
        ),
        ...reportBody<List<AbsentRow>>(
          data,
          onRetry: () => ref.invalidate(absentProvider(query)),
          data: (List<AbsentRow> rows) => _body(rows, canOpen),
        ),
      ],
    );
  }

  List<AbsentRow> _filtered(List<AbsentRow> all) => _band == null
      ? all
      : <AbsentRow>[
          for (final AbsentRow r in all)
            if (r.band == _band) r,
        ];

  List<Widget> _body(List<AbsentRow> all, bool canOpen) {
    if (all.isEmpty) {
      return const <Widget>[ReportEmpty('Nobody has been away that long.')];
    }
    final AbsentSummary summary = AbsentSummary(all);
    final List<AbsentRow> rows = _filtered(all);

    Widget tile(String? band, String label, int count, String? hint) =>
        StatTile(
          (label: label, value: '$count', hint: hint),
          key: ValueKey<String>('absent-band-${band ?? 'all'}'),
          selected: _band == band,
          onTap: () => setState(() => _band = band),
        );

    return <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Brand.spaceMd,
          Brand.spaceSm,
          Brand.spaceMd,
          0,
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) => Wrap(
            spacing: Brand.spaceSm,
            runSpacing: Brand.spaceSm,
            children: <Widget>[
              SizedBox(
                width: box.maxWidth,
                child: tile(
                  null,
                  'Away $_minDays+ days',
                  summary.total,
                  '${summary.total == 1 ? 'member' : 'members'} to call',
                ),
              ),
              for (int i = 0; i < absenceBands.length; i++)
                SizedBox(
                  width: (box.maxWidth - 2 * Brand.spaceSm) / 3,
                  child: tile(
                    absenceBands[i],
                    absenceBands[i],
                    summary.bands[i].value.toInt(),
                    null,
                  ),
                ),
            ],
          ),
        ),
      ),
      StatGrid(<Stat>[
        (
          label: 'Never visited',
          value: '${summary.neverVisited}',
          hint: 'Joined but never came in',
        ),
        (
          label: 'Dues among them',
          value: formatMoney(summary.duePaisa),
          hint: '${summary.owing} of ${summary.total} owe money',
        ),
        (
          label: 'Expiring soon',
          value: '${summary.expiring}',
          hint: 'membership ends within $expiringDays days',
        ),
      ]),
      const SectionTitle('How long they have been gone'),
      Padding(
        padding: reportGutter,
        child: BarList(items: summary.bands),
      ),
      SectionTitle(_band == null ? 'Members' : 'Members away $_band'),
      if (rows.isEmpty) const ReportEmpty('Nobody has been away that long.'),
      for (final AbsentRow row in rows)
        ReportRow(
          title: row.fullName,
          value: plural(row.daysAbsent, 'day'),
          details: <String>[
            '${row.memberCode} · ${row.homeBranchName} · ${row.phone}',
            <String>[
              row.lastSeenOn == null
                  ? 'Never seen'
                  : 'Last seen ${formatPlainDate(row.lastSeenOn!)}',
              if (row.membershipEndDate != null)
                'ends ${formatPlainDate(row.membershipEndDate!)}',
              if (row.duePaisa > 0) 'owes ${formatMoney(row.duePaisa)}',
            ].join(' · '),
          ],
          trailing: CallButton(row.phone),
          onTap: !canOpen
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MemberDetailScreen(memberId: row.memberId),
                  ),
                ),
        ),
    ];
  }
}
