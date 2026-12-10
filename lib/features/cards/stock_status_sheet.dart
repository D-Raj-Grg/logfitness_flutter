// Marking a printed card lost, retired, or found again.
//
// Mirrors the console's `components/cards/stock-status-dialog.tsx`; the title,
// body, reason placeholder and button words are its `COPY` table, transcribed.
//
// "Lost" and "retired" are the two that need a reason, and the sheet makes the
// desk give one before it will send: the database refuses without it, but a
// refusal after the keyboard has gone away is a worse place to learn it. The
// RPC also refuses while the card is in someone's hand ("Card 0004 is in
// someone's hand; revoke it first") -- that sentence is the database's, shown
// as written, because the desk's next move (revoke it from the member's
// profile) is in it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';
import 'package:logfitness_flutter/features/cards/card_actions_controller.dart';
import 'package:logfitness_flutter/features/cards/card_widgets.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';

/// One status's wording, copied from the console's `COPY`.
class _StatusCopy {
  const _StatusCopy({
    required this.trigger,
    required this.title,
    required this.body,
    required this.confirm,
    required this.busy,
    this.reasonHint,
  });

  final String trigger;
  final String Function(String label) title;
  final String body;
  final String confirm;
  final String busy;
  final String? reasonHint;
}

final Map<CardStockStatus, _StatusCopy> _copy = <CardStockStatus, _StatusCopy>{
  CardStockStatus.lost: _StatusCopy(
    trigger: 'Mark lost',
    title: (String label) => 'Mark $label as lost?',
    body:
        'It cannot be handed to a member until it turns up again. Say where it '
        'went missing.',
    confirm: 'Mark lost',
    busy: 'Marking...',
    reasonHint: 'Not returned at leaving',
  ),
  CardStockStatus.retired: _StatusCopy(
    trigger: 'Mark retired',
    title: (String label) => 'Retire $label?',
    body:
        'For a card that is damaged or withdrawn for good. Its number stays '
        'taken, so no new card prints with it.',
    confirm: 'Retire card',
    busy: 'Retiring...',
    reasonHint: 'Chip stopped reading',
  ),
  CardStockStatus.free: _StatusCopy(
    trigger: 'Mark found',
    title: (String label) => 'Put $label back in the free pile?',
    body: 'It can be handed to a member again. Its chip stays linked.',
    confirm: 'Mark found',
    busy: 'Working...',
  ),
};

/// The words on the button that opens the sheet for [status]: "Mark lost",
/// "Mark retired", "Mark found".
String stockStatusTrigger(CardStockStatus status) => _copy[status]!.trigger;

/// Opens the sheet. Resolves to the success message when the status changed,
/// `null` when the desk backed out.
Future<String?> showStockStatusSheet(
  BuildContext context, {
  required int cardNo,
  required CardStockStatus status,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Not draggable: a drag ends in `Navigator.pop`, which `PopScope` does not
    // see, so a swipe mid-save would lose the result.
    showDragHandle: false,
    enableDrag: false,
    builder: (BuildContext sheetContext) =>
        StockStatusSheet(cardNo: cardNo, status: status),
  );
}

/// The sheet's contents. Public so a test can pump it without a navigator.
class StockStatusSheet extends ConsumerStatefulWidget {
  const StockStatusSheet({
    required this.cardNo,
    required this.status,
    super.key,
  });

  final int cardNo;
  final CardStockStatus status;

  @override
  ConsumerState<StockStatusSheet> createState() => _StockStatusSheetState();
}

class _StockStatusSheetState extends ConsumerState<StockStatusSheet> {
  final TextEditingController _reason = TextEditingController();
  AppFailure? _failure;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool get _needsReason => widget.status != CardStockStatus.free;

  Future<void> _submit() async {
    setState(() => _failure = null);
    final CardActionOutcome outcome = await ref
        .read(cardActionsProvider.notifier)
        .setStatus(
          cardNo: widget.cardNo,
          status: widget.status,
          reason: _needsReason ? _reason.text : null,
        );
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
    final _StatusCopy copy = _copy[widget.status]!;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return CardSheetFrame(
      busy: busy,
      title: copy.title(cardLabel(widget.cardNo)),
      description: copy.body,
      children: <Widget>[
        if (_needsReason) ...<Widget>[
          TextField(
            key: const ValueKey<String>('stock-status-reason'),
            controller: _reason,
            enabled: !busy,
            maxLength: kCardStatusReasonMax,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Reason',
              hintText: copy.reasonHint,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: busy ? null : (_) => _submit(),
          ),
          const SizedBox(height: Brand.spaceSm),
        ],
        if (_failure != null) ...<Widget>[
          FailureView(failure: _failure!),
          const SizedBox(height: Brand.spaceMd),
        ],
        FilledButton(
          key: const ValueKey<String>('stock-status-submit'),
          style: _needsReason
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                )
              : null,
          // Disabled until there is a reason, so the button says what the
          // desk has yet to do instead of refusing a press.
          onPressed: busy || (_needsReason && _reason.text.trim().isEmpty)
              ? null
              : _submit,
          child: Text(busy ? copy.busy : copy.confirm),
        ),
      ],
    );
  }
}
