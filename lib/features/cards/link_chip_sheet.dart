// Telling printed card NO. 0004 which chip sits inside it.
//
// Mirrors the console's `components/cards/link-uid-dialog.tsx`, sentence for
// sentence. A new run of cards is printed and numbered before any chip has been
// seen: this is the step where the desk taps one on a reader and marries the
// number on the plastic to the chip inside, one card at a time, so that from
// then on the readers know the chip as that number.
//
// A refusal is shown inside the sheet, not as a snackbar behind it: a bottom
// sheet covers the bottom of the scaffold a snackbar lives in, and the one
// sentence that tells the desk "That chip is card 0007" is the one that must
// not be missed (the RPC's own words -- see `link_card_stock_uid`).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';
import 'package:logfitness_flutter/features/cards/card_actions_controller.dart';
import 'package:logfitness_flutter/features/cards/card_uid_picker.dart';
import 'package:logfitness_flutter/features/cards/card_widgets.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';

/// Opens the sheet. Resolves to the success message when the chip was linked,
/// `null` when the desk backed out.
Future<String?> showLinkChipSheet(BuildContext context, {required int cardNo}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Not draggable: a drag ends in `Navigator.pop`, which `PopScope` does not
    // see, so a swipe mid-save would lose the result.
    showDragHandle: false,
    enableDrag: false,
    builder: (BuildContext sheetContext) => LinkChipSheet(cardNo: cardNo),
  );
}

/// The sheet's contents. Public so a test can pump it without a navigator.
class LinkChipSheet extends ConsumerStatefulWidget {
  const LinkChipSheet({required this.cardNo, super.key});

  final int cardNo;

  @override
  ConsumerState<LinkChipSheet> createState() => _LinkChipSheetState();
}

class _LinkChipSheetState extends ConsumerState<LinkChipSheet> {
  final TextEditingController _manual = TextEditingController();
  String? _choice;
  AppFailure? _failure;

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  String _uid(List<UnassignedCardScan> scans) =>
      pickedCardUid(scans: scans, choice: _choice, manualUid: _manual.text);

  Future<void> _link(String uid) async {
    setState(() => _failure = null);
    final CardActionOutcome outcome = await ref
        .read(cardActionsProvider.notifier)
        .linkChip(cardNo: widget.cardNo, cardUid: uid);
    if (!mounted) {
      return;
    }
    switch (outcome) {
      case CardActionSucceeded(:final message):
        Navigator.of(context).pop(message);
      case CardActionFailed(:final failure):
        setState(() => _failure = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool busy = ref.watch(cardActionsProvider);
    final List<UnassignedCardScan> scans =
        ref.watch(unassignedCardScansProvider).value ??
        const <UnassignedCardScan>[];
    final String uid = _uid(scans);
    final String label = cardLabel(widget.cardNo);

    return CardSheetFrame(
      busy: busy,
      title: 'Link the chip in $label',
      description:
          'Tap $label on a reader, then pick that tap below. From then on the '
          'readers know this chip as $label.',
      children: <Widget>[
        CardUidPicker(
          choice: _choice,
          manualController: _manual,
          enabled: !busy,
          onChoice: (String value) => setState(() => _choice = value),
          onManualChanged: (_) => setState(() {}),
        ),
        if (_failure != null) ...<Widget>[
          const SizedBox(height: Brand.spaceMd),
          FailureView(failure: _failure!),
        ],
        const SizedBox(height: Brand.spaceMd),
        FilledButton(
          key: const ValueKey<String>('link-chip-submit'),
          onPressed: busy || uid.isEmpty ? null : () => _link(uid),
          child: Text(busy ? 'Linking...' : 'Link chip'),
        ),
      ],
    );
  }
}
