// The member profile's Freezes tab: how long this person has been frozen in
// total, whether they are frozen right now, and every freeze on record.
//
// The console's `FreezesTab` (`member-history-tabs.tsx`), on a phone. The
// numbers come first because they are what a desk is asked across the
// counter -- "how many days has she had off?" -- and the rows are the
// evidence behind them.
//
// **The total is not the sum of the rows.** History rows exist only from
// 2026-12-02; a freeze before that left nothing but `memberships.frozen_days`.
// So the total comes from the memberships, and when it is larger than the rows
// account for the difference is called out rather than left to look like an
// error.
//
// A history, not a control: nothing here freezes or unfreezes. That is the
// Actions tab. Reads through `member_detail_controller.dart`; a widget that
// builds a PostgREST query is a review failure (PLANNING.md §6).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/memberships/membership.dart';
import 'package:logfitness_flutter/data/memberships/membership_freeze.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/members/member_detail_controller.dart';
import 'package:logfitness_flutter/features/members/widgets/member_tab_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/memberships/freeze_line.dart';
import 'package:logfitness_flutter/features/memberships/membership_action_labels.dart';

class MemberFreezesTab extends ConsumerWidget {
  const MemberFreezesTab({required this.memberId, this.today, super.key});

  final String memberId;

  /// The gym's today, for "days left" and the running total. Null means
  /// `todayInOrgTimezone()`; a test passes one so it does not depend on the
  /// clock it happens to run on.
  final DateTime? today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<MembershipFreeze>> freezes = ref.watch(
      memberFreezesProvider(memberId),
    );
    // For the total only. While this loads (or fails) the total falls back to
    // what the history rows alone account for -- a floor, never a zero that
    // reads as "this member was never frozen".
    final List<Membership> memberships =
        ref.watch(memberMembershipsProvider(memberId)).value ??
        const <Membership>[];
    final DateTime gymToday = plainDate(today ?? todayInOrgTimezone());

    return MemberTabView<List<MembershipFreeze>>(
      value: freezes,
      onRetry: () => ref.invalidate(memberFreezesProvider(memberId)),
      onRefresh: () async {
        ref
          ..invalidate(memberProfileProvider(memberId))
          ..invalidate(memberMembershipsProvider(memberId));
        try {
          final _ = await ref.refresh(memberFreezesProvider(memberId).future);
        } catch (_) {
          // The tab shows its own failure, with its own retry.
        }
      },
      skeleton: const Column(
        children: <Widget>[
          SkeletonBlocks(count: 1, height: 152),
          SkeletonRows(count: 3),
        ],
      ),
      // The summary is worth showing with nothing under it ("Not frozen"), so
      // an empty list is handled below rather than replacing the tab.
      isEmpty: (List<MembershipFreeze> rows) => false,
      data: (List<MembershipFreeze> rows) {
        final int rowDays = freezeRowsDays(rows, gymToday);
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(Brand.spaceMd),
          children: <Widget>[
            _Summary(
              freezes: rows,
              rowDays: rowDays,
              totalFrozenDays: math.max(
                frozenDaysTotal(memberships, gymToday),
                rowDays,
              ),
              today: gymToday,
            ),
            const SizedBox(height: Brand.spaceMd),
            if (rows.isEmpty)
              const EmptyView(
                message:
                    'No freezes on record. Freeze a membership from the '
                    'Actions tab.',
                icon: Icons.ac_unit,
              )
            else
              for (final MembershipFreeze row in rows) ...<Widget>[
                _FreezeRow(freeze: row, today: gymToday),
                const Divider(height: 1),
              ],
          ],
        );
      },
    );
  }
}

/// Total days frozen, freezes on record, and whether they are frozen now.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.freezes,
    required this.rowDays,
    required this.totalFrozenDays,
    required this.today,
  });

  final List<MembershipFreeze> freezes;

  /// What the rows below account for ([freezeRowsDays]); the total can only
  /// exceed it by freezes from before the history table.
  final int rowDays;
  final int totalFrozenDays;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final int earlierDays = math.max(totalFrozenDays - rowDays, 0);
    MembershipFreeze? open;
    for (final MembershipFreeze row in freezes) {
      if (row.isOpen) {
        open = row;
        break;
      }
    }

    final TextStyle? label = theme.textTheme.labelMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final TextStyle? caption = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Container(
      padding: const EdgeInsets.all(Brand.spaceMd),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Brand.radiusMedium),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Total days frozen', style: label),
                    Text(
                      '$totalFrozenDays',
                      style: theme.textTheme.headlineMedium,
                    ),
                    Text(
                      earlierDays > 0
                          ? 'Includes ${dayCount(earlierDays)} from freezes '
                                'before 2 Dec 2026, not listed below'
                          : 'Added to the end date when each freeze ends',
                      style: caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Brand.spaceMd),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Freezes on record', style: label),
                    Text(
                      '${freezes.length}',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Brand.spaceMd),
          Text('Right now', style: label),
          if (open == null)
            Text(
              'Not frozen',
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else ...<Widget>[
            Text('Frozen', style: theme.textTheme.titleMedium),
            Text(
              open.plannedUntil != null
                  ? 'Resumes ${formatPlainDate(open.plannedUntil!)} · '
                        '${dayCount(open.daysLeftAt(today) ?? 0)} left'
                  : '${dayCount(open.daysAt(today))} so far · no end date, '
                        'unfreeze by hand',
              style: caption,
            ),
          ],
        ],
      ),
    );
  }
}

/// One freeze: the plan it paused, the days it covered, when it resumes, and
/// how it ended.
class _FreezeRow extends StatelessWidget {
  const _FreezeRow({required this.freeze, required this.today});

  final MembershipFreeze freeze;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final DateTime? resumes = freeze.resumes;
    final int? daysLeft = freeze.daysLeftAt(today);
    final String? notes = freeze.notes;
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    // The last frozen day is the day before it resumed.
    final String span = resumes == null
        ? '${formatPlainDate(freeze.frozenOn)} – open'
        : resumes.isAfter(freeze.frozenOn)
        ? '${formatPlainDate(freeze.frozenOn)} – '
              '${formatPlainDate(resumes.subtract(const Duration(days: 1)))}'
        : formatPlainDate(freeze.frozenOn);

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: Brand.spaceSm + Brand.spaceXs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  freeze.planName ?? '--',
                  style: theme.textTheme.titleSmall,
                ),
                Text(span, style: muted),
                Text(
                  resumes == null
                      ? 'When unfrozen'
                      : 'Resumes ${formatPlainDate(resumes)}',
                  style: muted,
                ),
                if (notes != null && notes.isNotEmpty)
                  Text(notes, style: muted),
              ],
            ),
          ),
          const SizedBox(width: Brand.spaceSm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                dayCount(freeze.daysAt(today)),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              if (freeze.isOpen && daysLeft != null)
                Text('$daysLeft left', style: muted),
              const SizedBox(height: Brand.spaceXs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Brand.spaceSm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: freeze.isOpen
                      ? scheme.secondaryContainer
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(Brand.radiusSmall),
                ),
                child: Text(
                  freeze.isOpen
                      ? 'Frozen now'
                      : freezeEndedLabel(freeze.endedBy),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: freeze.isOpen
                        ? scheme.onSecondaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
