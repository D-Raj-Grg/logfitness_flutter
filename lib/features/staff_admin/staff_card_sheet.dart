// Handing a staff member a door card: the console's `AssignCardDialog`
// (`components/staff/staff-card-access.tsx`) as a sheet, built the way
// `member_card_sheet.dart` is.
//
// Enrolment is a tap, not a typing exercise: the person taps the new card on a
// reader, the reader does not know it and files it as an unassigned scan, and
// the desk picks it here. Typing the UID is the fallback. The recent taps come
// from the member side's `unassignedCardScansProvider` (scoped to the shell's
// branches; RLS bounds them again).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';

/// Opens the sheet. Resolves to the success sentence once a card was
/// assigned, `null` when dismissed.
Future<String?> showStaffCardSheet(
  BuildContext context, {
  required String staffId,
  required bool replacing,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => StaffCardSheet(staffId: staffId, replacing: replacing),
  );
}

class StaffCardSheet extends ConsumerStatefulWidget {
  const StaffCardSheet({
    required this.staffId,
    required this.replacing,
    super.key,
  });

  final String staffId;
  final bool replacing;

  @override
  ConsumerState<StaffCardSheet> createState() => _StaffCardSheetState();
}

class _StaffCardSheetState extends ConsumerState<StaffCardSheet> {
  final TextEditingController _uid = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _uid.dispose();
    super.dispose();
  }

  Future<void> _assign(String cardUid) async {
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .assignStaffCard(
          staffId: widget.staffId,
          cardUid: cardUid,
          replace: widget.replacing,
        );
    if (!mounted) return;
    switch (outcome) {
      case StaffAdminSucceeded(:final String message):
        Navigator.of(context).pop(message);
      case StaffAdminFailed(:final failure):
        setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool busy = ref.watch(staffAdminProvider);
    final AsyncValue<List<UnassignedCardScan>> scans = ref.watch(
      unassignedCardScansProvider,
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Brand.spaceMd,
          0,
          Brand.spaceMd,
          Brand.spaceMd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              widget.replacing ? 'Replace their card' : 'Assign a card',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: Brand.spaceXs),
            Text(
              'Have them tap the new card on a door reader, then pick it '
              'below.${widget.replacing ? ' The card they have now stops '
                        'working and is recorded as replaced.' : ''}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: Brand.spaceSm),
              Text(
                _error!,
                key: const ValueKey<String>('staff-card-error'),
                style: TextStyle(color: scheme.error),
              ),
            ],
            const SizedBox(height: Brand.spaceMd),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Recent unknown cards',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey<String>('staff-card-refresh'),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Check for new taps'),
                  onPressed: () => ref.invalidate(unassignedCardScansProvider),
                ),
              ],
            ),
            AsyncValueView<List<UnassignedCardScan>>(
              skeleton: const SkeletonRows(count: 3, horizontalPadding: 0),
              value: scans,
              onRetry: () => ref.invalidate(unassignedCardScansProvider),
              isEmpty: (List<UnassignedCardScan> rows) => rows.isEmpty,
              emptyMessage: 'No unknown cards tapped in the last week.',
              data: (List<UnassignedCardScan> rows) => Column(
                children: <Widget>[
                  for (final UnassignedCardScan scan in rows)
                    ListTile(
                      key: ValueKey<String>('staff-card-scan-${scan.id}'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.contactless_outlined),
                      title: Text(scan.cardUid),
                      subtitle: Text(
                        '${scan.deviceName ?? 'A reader'} · '
                        '${formatDateTime(scan.lastSeenAt)}'
                        '${scan.scanCount > 1 ? ' · ${scan.scanCount} taps' : ''}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: busy ? null : () => _assign(scan.cardUid),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Brand.spaceMd),
            Text(
              'Type the card number instead',
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Brand.spaceSm),
            TextField(
              key: const ValueKey<String>('staff-card-uid'),
              controller: _uid,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Card UID',
                hintText: '04:A3:1B:2C',
                helperText: 'Hex, with or without colons or spaces.',
              ),
              onSubmitted: busy ? null : _assign,
            ),
            const SizedBox(height: Brand.spaceMd),
            FilledButton(
              key: const ValueKey<String>('staff-card-assign'),
              onPressed: busy ? null : () => _assign(_uid.text),
              child: Text(
                busy
                    ? 'Saving...'
                    : widget.replacing
                    ? 'Replace card'
                    : 'Assign card',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
