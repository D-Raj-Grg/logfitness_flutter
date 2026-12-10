// "In the gym now": the section of the check-in screen that lists who is
// inside and lets the desk check them out.
//
// The console's `InGymNow` (`components/attendance/in-gym-now.tsx`) and its
// "In the gym now" stat, in one block: the heading with the count, then the
// roster newest arrival first -- the person the desk is most likely to be
// asked about is the one who just walked past. Copy is the console's.
//
// The caller decides whether to show it at all (`trackCheckOutProvider`); this
// widget assumes the gym records check-out.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/attendance/in_gym_row.dart';
import 'package:logfitness_flutter/data/photos/member_photos_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/attendance.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/attendance/in_gym_controller.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/members/widgets/member_avatar.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

const Key inGymNowKey = Key('in-gym-now');
const Key inGymNowEmptyKey = Key('in-gym-now-empty');

/// The key of the Check out button on the row for [attendanceId].
Key checkOutButtonKey(String attendanceId) =>
    ValueKey<String>('check-out-$attendanceId');

class InGymNowSection extends ConsumerWidget {
  const InGymNowSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<InGymRow>> roster = ref.watch(inGymNowProvider);
    // A failed re-read keeps the old value; its count is no longer true.
    final List<InGymRow>? rows = roster.hasError ? null : roster.value;

    return Padding(
      key: inGymNowKey,
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        Brand.spaceMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'In the gym now',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (rows != null)
                Text(
                  '${rows.length}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
            ],
          ),
          Text(
            'Not yet checked out',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Brand.spaceSm),
          roster.when(
            // A refresh keeps showing the people still inside while it
            // re-reads; a spinner in their place would hide the very rows the
            // desk is about to tap.
            skipLoadingOnReload: true,
            loading: () =>
                const SkeletonRows(count: 2, leading: 36, horizontalPadding: 0),
            error: (Object error, StackTrace stackTrace) => FailureView(
              failure: mapError(error, stackTrace),
              onRetry: () => ref.invalidate(inGymNowProvider),
            ),
            data: (List<InGymRow> people) =>
                people.isEmpty ? const _Empty() : _Roster(rows: people),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      key: inGymNowEmptyKey,
      width: double.infinity,
      padding: const EdgeInsets.all(Brand.spaceLg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Brand.radiusMedium),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: <Widget>[
          Text(
            'Nobody is in the gym',
            style: theme.textTheme.titleSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Brand.spaceXs),
          Text(
            'Check someone in and they will appear here until they leave.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Roster extends ConsumerWidget {
  const _Roster({required this.rows});

  final List<InGymRow> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // One signing round trip for the whole roster, not one per row.
    final Map<String, String> photoUrls =
        ref
            .watch(
              memberPhotoUrlsProvider(
                MemberPhotoPaths(rows.map((InGymRow r) => r.photoPath)),
              ),
            )
            .value ??
        const <String, String>{};

    return Column(
      children: <Widget>[
        for (final InGymRow row in rows)
          _PersonRow(
            // Keyed by the visit: a row's own failure message lives in its
            // state, and without a key it would slide onto whoever moves into
            // its place when the roster re-reads.
            key: ValueKey<String>(row.attendanceId),
            row: row,
            photoUrl: photoUrls[row.photoPath],
          ),
      ],
    );
  }
}

class _PersonRow extends ConsumerStatefulWidget {
  const _PersonRow({required this.row, this.photoUrl, super.key});

  final InGymRow row;
  final String? photoUrl;

  @override
  ConsumerState<_PersonRow> createState() => _PersonRowState();
}

class _PersonRowState extends ConsumerState<_PersonRow> {
  /// Why this row's last check-out did not go through, shown under its button.
  String? _error;

  Future<void> _checkOut() async {
    setState(() => _error = null);

    final CheckOutOutcome outcome = await ref
        .read(checkOutControllerProvider.notifier)
        .checkOut(widget.row.attendanceId, memberId: widget.row.memberId);
    if (!mounted) {
      return;
    }

    switch (outcome) {
      case CheckedOut():
        // The row leaves the roster; nothing to say about a person who is no
        // longer on the list.
        break;
      case AlreadyCheckedOut():
        setState(() => _error = kAlreadyCheckedOutMessage);
      case CheckOutFailed(:final AppFailure failure):
        setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final InGymRow row = widget.row;
    final bool saving = ref
        .watch(checkOutControllerProvider)
        .contains(row.attendanceId);
    // The console's `canOpenMember` (`members.view`).
    final bool canOpenMember = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.lookUpMember);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Brand.spaceSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MemberAvatar(
            fullName: row.fullName,
            signedUrl: widget.photoUrl,
            radius: 18,
          ),
          const SizedBox(width: Brand.spaceMd),
          Expanded(
            child: InkWell(
              onTap: !canOpenMember
                  ? null
                  : () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            MemberDetailScreen(memberId: row.memberId),
                      ),
                    ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    row.fullName,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    <String>[
                      if (row.memberCode != null) row.memberCode!,
                      'in for ${formatMinutesIn(row.minutesIn)}',
                      'since ${formatTime(row.checkedInAt)}',
                    ].join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (row.duePaisa > 0)
                    Text(
                      '${formatMoney(row.duePaisa)} due',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: Brand.spaceSm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              OutlinedButton(
                key: checkOutButtonKey(row.attendanceId),
                onPressed: saving ? null : () => unawaited(_checkOut()),
                child: Text(saving ? 'Saving...' : 'Check out'),
              ),
              if (_error != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Padding(
                    padding: const EdgeInsets.only(top: Brand.spaceXs),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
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
