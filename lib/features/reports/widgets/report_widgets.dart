// The frame every report shares: app bar with export, the branch in scope, the
// period picker, and one rendering of loading, failed and empty.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';
import 'package:logfitness_flutter/features/reports/report_period.dart';
import 'package:logfitness_flutter/features/reports/widgets/report_charts.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/branch_switcher.dart';

const EdgeInsets reportGutter = EdgeInsets.symmetric(horizontal: Brand.spaceMd);

/// A pushed report screen. [children] are built lazily, so a long list of rows
/// costs only what is on screen.
class ReportScaffold extends ConsumerWidget {
  const ReportScaffold({
    required this.title,
    required this.onRefresh,
    required this.children,
    this.description,
    this.action,
    super.key,
  });

  final String title;

  /// The definition of what is counted, in the console's words.
  final String? description;
  final Widget? action;
  final Future<void> Function() onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final String scope = branchScopeLabel(
      ref.watch(branchScopeProvider),
      ref.watch(branchNamesProvider),
    );
    final List<Widget> all = <Widget>[
      if (ref.watch(branchSwitcherOfferedProvider))
        Row(
          children: <Widget>[
            const SizedBox(width: Brand.spaceXs),
            const BranchSwitcher(),
            Semantics(label: 'Showing $scope', child: const SizedBox.shrink()),
          ],
        ),
      if (description != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            Brand.spaceSm,
            Brand.spaceMd,
            Brand.spaceXs,
          ),
          child: Text(
            description!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ...children,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(title), actions: <Widget>[?action]),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: Brand.spaceXl),
            itemCount: all.length,
            itemBuilder: (BuildContext context, int i) => all[i],
          ),
        ),
      ),
    );
  }
}

/// A read's three states as list children: skeleton, failure, or [data].
List<Widget> reportBody<T>(
  AsyncValue<T> value, {
  required VoidCallback onRetry,
  required List<Widget> Function(T value) data,
  int skeletonRows = 6,
}) {
  // A failed read Riverpod is retrying on its own is "loading" with an error:
  // say the failure now.
  if (value.hasError && (!value.isLoading || value.retrying)) {
    return <Widget>[
      Padding(
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: FailureView(
          failure: mapError(value.error!, value.stackTrace),
          onRetry: onRetry,
        ),
      ),
    ];
  }
  final T? loaded = value.value;
  if (loaded == null) {
    return <Widget>[SkeletonRows(count: skeletonRows)];
  }
  return data(loaded);
}

/// "Nothing in this period", said plainly.
class ReportEmpty extends StatelessWidget {
  const ReportEmpty(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) =>
      EmptyView(message: message, icon: Icons.bar_chart_outlined);
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {this.description, super.key});

  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceLg,
        Brand.spaceMd,
        Brand.spaceSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          if (description != null)
            Text(
              description!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Headline figures, two to a row; the first of an odd set takes the width.
class StatGrid extends StatelessWidget {
  const StatGrid(this.stats, {super.key});

  final List<Stat> stats;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        0,
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          // One column when large text would crush two.
          final bool wide =
              MediaQuery.textScalerOf(context).scale(1) <= 1.3 &&
              box.maxWidth >= 300;
          final double half = (box.maxWidth - Brand.spaceSm) / 2;
          return Wrap(
            spacing: Brand.spaceSm,
            runSpacing: Brand.spaceSm,
            children: <Widget>[
              for (int i = 0; i < stats.length; i++)
                SizedBox(
                  width: !wide || (stats.length.isOdd && i == 0)
                      ? box.maxWidth
                      : half,
                  child: StatTile(stats[i]),
                ),
            ],
          );
        },
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile(this.stat, {this.onTap, this.selected = false, super.key});

  final Stat stat;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color muted = selected
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;

    return Material(
      color: selected
          ? scheme.primaryContainer
          : scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(Brand.radiusMedium),
      child: InkWell(
        borderRadius: BorderRadius.circular(Brand.radiusMedium),
        onTap: onTap,
        child: Semantics(
          button: onTap != null,
          selected: onTap == null ? null : selected,
          child: Padding(
            padding: const EdgeInsets.all(Brand.spaceSm + Brand.spaceXs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  stat.label,
                  style: theme.textTheme.labelMedium?.copyWith(color: muted),
                ),
                const SizedBox(height: Brand.spaceXs),
                Text(
                  stat.value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: selected ? muted : scheme.onSurface,
                    fontFeatures: tabularFigures,
                  ),
                ),
                if (stat.hint != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    stat.hint!,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of a report table, laid out for a phone: what it is and its key
/// figure on top, the other columns underneath.
class ReportRow extends StatelessWidget {
  const ReportRow({
    required this.title,
    this.value,
    this.details = const <String>[],
    this.onTap,
    this.trailing,
    this.strong = false,
    super.key,
  });

  final String title;
  final String? value;
  final List<String> details;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: Brand.spaceSm + 2),
        margin: reportGutter,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(title, style: theme.textTheme.titleSmall),
                      ),
                      if (value != null) ...<Widget>[
                        const SizedBox(width: Brand.spaceSm),
                        Text(
                          value!,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: strong ? FontWeight.w700 : null,
                            fontFeatures: tabularFigures,
                          ),
                        ),
                      ],
                    ],
                  ),
                  for (final String line in details) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      line,
                      style: muted.copyWith(fontFeatures: tabularFigures),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...<Widget>[
              const SizedBox(width: Brand.spaceXs),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// What the picker holds; [resolve] turns it into dates against the gym's
/// today each time, so a screen left open overnight moves on.
class PeriodChoice {
  const PeriodChoice({
    this.preset = PeriodPreset.last30,
    this.groupBy = ReportGroup.day,
    this.from,
    this.to,
  });

  final PeriodPreset preset;
  final ReportGroup groupBy;
  final DateTime? from;
  final DateTime? to;

  ReportPeriod resolve(DateTime today) => ReportPeriod.resolve(
    today,
    preset: preset,
    groupBy: groupBy,
    customFrom: from,
    customTo: to,
  );
}

class PeriodPicker extends StatelessWidget {
  const PeriodPicker({
    required this.choice,
    required this.onChanged,
    this.grouped = true,
    super.key,
  });

  final PeriodChoice choice;
  final ValueChanged<PeriodChoice> onChanged;

  /// False for a report with no grouping of its own.
  final bool grouped;

  Future<void> _pickRange(BuildContext context, ReportPeriod current) async {
    final DateTime today = todayInOrgTimezone();
    DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(today.year + 1, 12, 31),
      currentDate: local(today),
      initialDateRange: DateTimeRange(
        start: local(current.from),
        end: local(current.to),
      ),
    );
    if (picked == null) return;
    onChanged(
      PeriodChoice(
        preset: PeriodPreset.custom,
        groupBy: choice.groupBy,
        from: DateTime.utc(
          picked.start.year,
          picked.start.month,
          picked.start.day,
        ),
        to: DateTime.utc(picked.end.year, picked.end.month, picked.end.day),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ReportPeriod period = choice.resolve(todayInOrgTimezone());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: reportGutter,
          child: Row(
            spacing: Brand.spaceSm,
            children: <Widget>[
              for (final PeriodPreset preset in PeriodPreset.values)
                ChoiceChip(
                  key: ValueKey<String>('period-${preset.name}'),
                  label: Text(preset.label),
                  selected: choice.preset == preset,
                  onSelected: (_) => preset == PeriodPreset.custom
                      ? _pickRange(context, period)
                      : onChanged(
                          PeriodChoice(preset: preset, groupBy: choice.groupBy),
                        ),
                ),
            ],
          ),
        ),
        Padding(
          padding: reportGutter,
          child: Wrap(
            spacing: Brand.spaceMd,
            runSpacing: Brand.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: <Widget>[
              Text(period.title, style: Theme.of(context).textTheme.labelLarge),
              if (grouped)
                SegmentedButton<ReportGroup>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: <ButtonSegment<ReportGroup>>[
                    for (final ReportGroup g in ReportGroup.values)
                      ButtonSegment<ReportGroup>(
                        value: g,
                        label: Text(g.label),
                      ),
                  ],
                  selected: <ReportGroup>{choice.groupBy},
                  onSelectionChanged: (Set<ReportGroup> picked) => onChanged(
                    PeriodChoice(
                      preset: choice.preset,
                      groupBy: picked.single,
                      from: choice.from,
                      to: choice.to,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
