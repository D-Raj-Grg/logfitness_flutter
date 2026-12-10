// Handing a member an access card.
//
// THE DESK STARTS FROM THE NUMBER PRINTED ON THE CARD ("NO. 0004"), the way the
// console's member page does (`components/members/member-card-access.tsx`): a
// numbered card whose chip is already linked needs nothing more, one whose chip
// is not linked yet also needs a tap (or a typed UID), and a card with no
// printed number -- the older chips that were linked straight to a member
// before printed cards existed -- is picked from the taps alone, as before.
// "Leave blank for a card with no printed number."
//
// Enrolment of the chip is still tap-first: the member taps their new card on
// the reader at the door, the reader does not know it and `rfid_check_in` files
// it under `unassigned_card_scans`, and the desk picks that tap here
// (`card_uid_picker.dart`). Typing the UID is the fallback, for a card with the
// UID printed on it or a reader that is offline.
//
// The recent taps are scoped to the branches the shell is looking at
// (`branchScopeProvider`), and RLS bounds them again independently.
//
// A refusal -- "Card 0004 is marked lost", "That card belongs to M00012",
// `42501` for another branch's member -- is shown inside the sheet in the
// database's own words. A snackbar would sit behind a bottom sheet.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';
import 'package:logfitness_flutter/features/cards/card_actions_controller.dart';
import 'package:logfitness_flutter/features/cards/card_labels.dart';
import 'package:logfitness_flutter/features/cards/card_lookups.dart';
import 'package:logfitness_flutter/features/cards/card_uid_picker.dart';
import 'package:logfitness_flutter/features/cards/card_widgets.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';
import 'package:logfitness_flutter/features/members/member_detail_controller.dart';

/// Opens the sheet. Resolves to the success message when a card was
/// assigned, `null` when the desk backed out.
///
/// [currentCardUid] is the card the member already holds, if any; assigning
/// then replaces it, and the sheet says so before anything is pressed.
Future<String?> showMemberCardSheet(
  BuildContext context, {
  required String memberId,
  required String fullName,
  String? currentCardUid,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) => MemberCardSheet(
      memberId: memberId,
      fullName: fullName,
      currentCardUid: currentCardUid,
    ),
  );
}

/// The sheet's contents. Public so a test can pump it without a navigator.
class MemberCardSheet extends ConsumerStatefulWidget {
  const MemberCardSheet({
    required this.memberId,
    required this.fullName,
    this.currentCardUid,
    super.key,
  });

  final String memberId;
  final String fullName;
  final String? currentCardUid;

  @override
  ConsumerState<MemberCardSheet> createState() => _MemberCardSheetState();
}

class _MemberCardSheetState extends ConsumerState<MemberCardSheet> {
  final TextEditingController _cardNo = TextEditingController();
  final TextEditingController _manual = TextEditingController();
  String? _choice;
  AppFailure? _failure;

  bool get _replacing => widget.currentCardUid != null;

  @override
  void dispose() {
    _cardNo.dispose();
    _manual.dispose();
    super.dispose();
  }

  Future<void> _submit({required int? cardNo, required String uid}) async {
    setState(() => _failure = null);

    final String message;
    if (cardNo != null) {
      // A numbered card. A chip is sent only when the card has none linked
      // yet; otherwise the number is the whole instruction.
      final CardStockOverview? card = ref
          .read(cardStockLookupProvider(cardNo))
          .value;
      final CardActionOutcome outcome = await ref
          .read(cardActionsProvider.notifier)
          .assign(
            memberId: widget.memberId,
            cardNo: cardNo,
            cardUid: card != null && !card.hasChip ? uid : null,
            replace: _replacing,
          );
      if (!mounted) {
        return;
      }
      switch (outcome) {
        case CardActionSucceeded(message: final String sent):
          message = sent;
        case CardActionFailed(:final failure):
          setState(() => _failure = failure);
          return;
      }
    } else {
      // A card with no printed number: the chip alone.
      final MemberAdminOutcome outcome = await ref
          .read(memberAdminProvider.notifier)
          .assignCard(
            memberId: widget.memberId,
            cardUid: uid,
            replace: _replacing,
          );
      if (!mounted) {
        return;
      }
      switch (outcome) {
        case MemberAdminSucceeded(message: final String? sent):
          message = sent ?? 'Card assigned';
          // An unnumbered chip replaces whatever printed number they held, so
          // the profile's "NO. 0004" would otherwise outlive the card it names.
          ref.invalidate(memberProfileProvider(widget.memberId));
        case MemberAdminFailed(:final failure):
          setState(() => _failure = failure);
          return;
      }
    }
    Navigator.of(context).pop(message);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool busy =
        ref.watch(memberAdminProvider) || ref.watch(cardActionsProvider);

    final bool hasNumber = _cardNo.text.trim().isNotEmpty;
    final int? typedNo = parseCardNo(_cardNo.text);
    final AsyncValue<CardStockOverview?>? lookup = typedNo == null
        ? null
        : ref.watch(cardStockLookupProvider(typedNo));
    final CardStockOverview? card = lookup?.value;

    // A numbered card with its chip linked wants no UID: the number alone is
    // the whole instruction. Otherwise the picker supplies it.
    final bool chipKnown = card != null && card.hasChip;
    final bool needsUid = !hasNumber || (card != null && !card.hasChip);
    final List<UnassignedCardScan> scans = needsUid
        ? (ref.watch(unassignedCardScansProvider).value ??
              const <UnassignedCardScan>[])
        : const <UnassignedCardScan>[];
    final String uid = pickedCardUid(
      scans: scans,
      choice: _choice,
      manualUid: _manual.text,
    );

    final bool unusable =
        card != null && card.effectiveStatus != CardStockEffectiveStatus.free;
    final bool canSubmit =
        !busy &&
        (hasNumber
            ? typedNo != null &&
                  card != null &&
                  !unusable &&
                  (chipKnown || uid.isNotEmpty)
            : uid.isNotEmpty);

    final (String hint, bool hintIsProblem) = _hint(
      hasNumber: hasNumber,
      typedNo: typedNo,
      lookup: lookup,
    );

    return CardSheetFrame(
      title: _replacing ? 'Replace access card' : 'Assign an access card',
      description:
          'Type the number printed on the card. If it has not been tapped on '
          'a reader yet, have ${widget.fullName} tap it and pick it below.'
          '${_replacing ? ' Card ${widget.currentCardUid} stops working the moment the new one is assigned.' : ''}',
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('member-card-no'),
          controller: _cardNo,
          enabled: !busy,
          keyboardType: TextInputType.number,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: 'Printed card number',
            hintText: 'e.g. 0004',
            helperText: hint,
            helperMaxLines: 3,
            helperStyle: hintIsProblem ? TextStyle(color: scheme.error) : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        if (needsUid) ...<Widget>[
          const SizedBox(height: Brand.spaceMd),
          CardUidPicker(
            choice: _choice,
            manualController: _manual,
            enabled: !busy,
            onChoice: (String value) => setState(() => _choice = value),
            onManualChanged: (_) => setState(() {}),
          ),
        ],
        if (_failure != null) ...<Widget>[
          const SizedBox(height: Brand.spaceMd),
          FailureView(failure: _failure!),
        ],
        const SizedBox(height: Brand.spaceMd),
        FilledButton(
          key: const ValueKey<String>('member-card-assign'),
          onPressed: canSubmit
              ? () => _submit(cardNo: hasNumber ? typedNo : null, uid: uid)
              : null,
          child: Text(
            busy ? 'Saving...' : (_replacing ? 'Replace card' : 'Assign card'),
          ),
        ),
      ],
    );
  }

  /// The line under the number box, and whether it is a problem (so it reads
  /// as one). The console's copy, in its order.
  (String, bool) _hint({
    required bool hasNumber,
    required int? typedNo,
    required AsyncValue<CardStockOverview?>? lookup,
  }) {
    if (!hasNumber) {
      return ('Leave blank for a card with no printed number.', false);
    }
    if (typedNo == null) {
      return (kCardNoMessage, false);
    }
    if (lookup == null || lookup.isLoading) {
      return ('Looking up the card...', false);
    }
    if (lookup.hasError) {
      // Verbatim, and a problem: nothing is known about this card, so the
      // button stays off rather than guessing.
      return (mapError(lookup.error!, lookup.stackTrace).message, true);
    }
    final CardStockOverview? card = lookup.value;
    if (card == null) {
      return ('No card numbered ${formatCardNo(typedNo)}', true);
    }
    final String label = cardLabel(typedNo);
    if (card.effectiveStatus == CardStockEffectiveStatus.free &&
        !card.hasChip) {
      return (
        '$label has no chip linked yet — tap it on a reader or type its UID',
        false,
      );
    }
    return (
      '$label · ${cardStockSummary(card)}',
      card.effectiveStatus != CardStockEffectiveStatus.free,
    );
  }
}
