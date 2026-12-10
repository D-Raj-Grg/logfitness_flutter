// Choosing which chip: a tap the readers have just seen, or a UID typed in.
//
// Enrolment is a tap, not a typing exercise: the card is tapped on a reader,
// the reader does not know it and files it as an unassigned scan
// (`rfid_check_in`), and the desk picks it here. Typing the UID is the fallback
// for a card read some other way. This is the console's `CardUidPicker`
// (`components/cards/card-uid-picker.tsx`) on a phone, and it serves three
// sheets -- link a chip, assign a numbered card, and the member's own card
// sheet -- so the three cannot disagree about which tap is selected.
//
// THE DEFAULT IS THE NEWEST TAP, and the console's rule is kept: until the desk
// picks something the newest tap is selected -- including one a refresh has
// just brought in -- else typing. A refresh can also take the chosen tap away
// (assigned meanwhile); the fallback is the same. So the common case, one new
// card tapped a moment ago, is one press of the sheet's button.
//
// A tap from a chip that is already a printed card is labelled with that
// number ("Card 0004 · ..."), because that is what the desk is holding and a
// UID alone says nothing to a person.
//
// STATELESS ON PURPOSE. The sheet owns [choice] and the typed text, because
// the sheet needs the resolved UID for its own button -- see [pickedCardUid].
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/cards/card_lookups.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';

/// The "type it instead" choice. Not a UID: UIDs are hex, and `manual` is not.
const String kManualCardUid = 'manual';

/// Which choice is actually selected: [choice] if it is still on offer,
/// otherwise the newest tap, otherwise typing.
String selectedCardUidChoice(List<UnassignedCardScan> scans, String? choice) {
  if (choice == kManualCardUid) {
    return kManualCardUid;
  }
  if (choice != null &&
      scans.any((UnassignedCardScan s) => s.cardUid == choice)) {
    return choice;
  }
  return scans.isEmpty ? kManualCardUid : scans.first.cardUid;
}

/// The chip UID the picker stands for right now, as typed or tapped. Empty
/// when nothing usable is picked. Not validated -- the controller normalises
/// and checks it, so the rule is stated once.
String pickedCardUid({
  required List<UnassignedCardScan> scans,
  required String? choice,
  required String manualUid,
}) {
  final String selected = selectedCardUidChoice(scans, choice);
  return selected == kManualCardUid ? manualUid.trim() : selected;
}

class CardUidPicker extends ConsumerWidget {
  const CardUidPicker({
    required this.choice,
    required this.manualController,
    required this.onChoice,
    this.onManualChanged,
    this.enabled = true,
    this.legend = 'Recent unknown cards',
    super.key,
  });

  /// The desk's explicit choice, or null for "the newest tap".
  final String? choice;
  final TextEditingController manualController;
  final ValueChanged<String> onChoice;
  final ValueChanged<String>? onManualChanged;
  final bool enabled;
  final String legend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AsyncValue<List<UnassignedCardScan>> scans = ref.watch(
      unassignedCardScansProvider,
    );
    final Map<String, int> numbers =
        ref.watch(scanCardNumbersProvider).value ?? const <String, int>{};
    final String selected = selectedCardUidChoice(
      scans.value ?? const <UnassignedCardScan>[],
      choice,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                legend,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey<String>('card-uid-refresh'),
              tooltip: 'Check for new taps',
              icon: const Icon(Icons.refresh),
              onPressed: () => ref.invalidate(unassignedCardScansProvider),
            ),
          ],
        ),
        AsyncValueView<List<UnassignedCardScan>>(
          skeleton: const SkeletonRows(count: 3, horizontalPadding: 0),
          value: scans,
          onRetry: () => ref.invalidate(unassignedCardScansProvider),
          isEmpty: (List<UnassignedCardScan> rows) => rows.isEmpty,
          emptyMessage:
              'No unknown cards tapped lately. Tap the card on a reader, '
              'then check for new taps.',
          data: (List<UnassignedCardScan> rows) => Column(
            children: <Widget>[
              for (final UnassignedCardScan scan in rows)
                _ChoiceTile(
                  key: ValueKey<String>('card-uid-scan-${scan.id}'),
                  selected: selected == scan.cardUid,
                  enabled: enabled,
                  onTap: () => onChoice(scan.cardUid),
                  title: numbers[scan.cardUid] == null
                      ? scan.cardUid
                      : 'Card ${formatCardNo(numbers[scan.cardUid]!)} · ${scan.cardUid}',
                  subtitle: <String>[
                    scan.deviceName ?? 'A reader',
                    formatDateTime(scan.lastSeenAt),
                    if (scan.scanCount > 1) '${scan.scanCount} taps',
                  ].join(' · '),
                ),
            ],
          ),
        ),
        _ChoiceTile(
          key: const ValueKey<String>('card-uid-manual'),
          selected: selected == kManualCardUid,
          enabled: enabled,
          onTap: () => onChoice(kManualCardUid),
          title: 'Type the chip UID instead',
        ),
        if (selected == kManualCardUid) ...<Widget>[
          const SizedBox(height: Brand.spaceSm),
          TextField(
            key: const ValueKey<String>('card-uid-field'),
            controller: manualController,
            enabled: enabled,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Card UID',
              hintText: '04:A3:1B:2C',
              helperText: 'Hex, with or without colons or spaces.',
            ),
            onChanged: onManualChanged,
          ),
        ],
      ],
    );
  }
}

/// One radio-style row. A `ListTile` with an icon rather than `RadioListTile`,
/// whose `groupValue`/`onChanged` are deprecated as of Flutter 3.32 in favour
/// of a `RadioGroup` ancestor this one-of-N list has no other use for.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.selected,
    required this.enabled,
    required this.onTap,
    required this.title,
    this.subtitle,
    super.key,
  });

  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        selected: selected,
        enabled: enabled,
        leading: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        ),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}
