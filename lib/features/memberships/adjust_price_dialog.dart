// "Adjust price": re-pricing a membership after the sale, mirroring the
// console's dialog (`logfitness_saas/components/memberships/member-action-panel.tsx`
// and `AdjustDiscountForm` in `membership-status-forms.tsx`).
//
// Why it exists: a gym rings up Rs 6,600, the member comes back the same week
// and negotiates Rs 6,000, and the owner agrees. The discount is frozen once a
// membership is sold, so before this the only route was cancel-and-resell,
// which burns an invoice number and tells an auditor a story that did not
// happen. `adjust_membership_discount` is the door; this is the form in front
// of it.
//
// What the desk types is the price that was agreed ("make it 6,000"), because
// that is the number the conversation produced. What is *sent* is the
// discount -- the invoice subtotal minus that price -- because the plan's price
// and the subtotal never move. [AdjustPriceFigures] is that arithmetic, kept
// apart from the widget so it can be tested without one.
//
// Two of the RPC's refusals are stated before the round trip and disable the
// button: a price can only come down, and never below what has already been
// collected. They are a courtesy, not the rule -- the rule is in the
// migration, and the RPC also refuses anyone who is not an owner or the
// branch's manager. Every gate in here is UX only (CLAUDE.md).
//
// The dialog returns what it collected and the panel performs the write, the
// same split as "Adjust the dates": the failure then goes through the one
// `showFailureSnackBar` path that gives a `42501` its refusal treatment.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/payments/invoice.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/features/common/picker_field.dart';
import 'package:logfitness_flutter/features/members/member_labels.dart'
    show discountReasonLabel;
import 'package:logfitness_flutter/features/payments/payment_formatting.dart'
    show rupeesFromPaisa;

const Key adjustPriceFieldKey = Key('adjust-price-field');
const Key adjustPriceReasonPickerKey = Key('adjust-price-discount-reason');
const Key adjustPriceNoteFieldKey = Key('adjust-price-discount-note');
const Key adjustPriceReasonFieldKey = Key('adjust-price-reason');
const Key adjustPriceSubmitKey = Key('adjust-price-submit');

/// The answers worth one tap for "why was the price changed", verbatim from
/// the console's `AdjustDiscountForm`. Everything else is typed.
const List<String> adjustPriceReasonPresets = <String>[
  'Negotiated with the member',
  'Corrected an over-charge',
  'Matched a quoted price',
  'Manager approved',
];

/// What the dialog collected, ready for `MembershipActions.adjustDiscount`.
@immutable
class AdjustPriceInput {
  const AdjustPriceInput({
    required this.discountPaisa,
    required this.discountReason,
    required this.discountNote,
    required this.reason,
  });

  /// The whole new discount against the invoice subtotal -- not the extra.
  final int discountPaisa;
  final DiscountReason discountReason;

  /// Only for [DiscountReason.other]; null for every other reason.
  final String? discountNote;

  /// Why the price changed. Appended to the membership's notes by the RPC.
  final String reason;
}

/// The numbers the dialog shows and the RPC will be judged against, worked out
/// from the invoice as it was read and the price as it is typed.
///
/// Money stays integer paisa throughout (CLAUDE.md); the only decimal is the
/// text the desk types, parsed once by [toPaisa].
@immutable
class AdjustPriceFigures {
  const AdjustPriceFigures({
    required this.subtotalPaisa,
    required this.currentDiscountPaisa,
    required this.paidPaisa,
    required this.typed,
  });

  /// What was billed. Does not move: the plan's price is a fact.
  final int subtotalPaisa;
  final int currentDiscountPaisa;

  /// Already collected against the invoice.
  final int paidPaisa;

  /// The price field's text, as typed.
  final String typed;

  int get currentTotalPaisa => subtotalPaisa - currentDiscountPaisa;

  /// The typed price as paisa, or null when the field is blank or is not an
  /// amount. Null rather than zero: the console's input is `type=number` and
  /// `required`, which keeps a blank field from being submitted as a price of
  /// nothing, and a text field has to say the same thing itself.
  int? get _parsed {
    final String trimmed = typed.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      final int paisa = toPaisa(trimmed);
      return paisa < 0 ? null : paisa;
    } on FormatException {
      return null;
    }
  }

  /// Whether the field holds an amount at all.
  bool get isAmount => _parsed != null;

  int get nextTotalPaisa => _parsed ?? 0;

  /// What reaches the RPC: the subtotal minus the price agreed.
  int get discountPaisa => subtotalPaisa - nextTotalPaisa;

  /// How much *more* comes off than does today.
  int get moreOffPaisa => discountPaisa - currentDiscountPaisa;

  /// "A price can only come down." Charging more, or the same, is not a
  /// correction. Only meaningful once [isAmount].
  bool get tooHigh => isAmount && nextTotalPaisa >= currentTotalPaisa;

  /// Money already in the drawer leaves by the refund door, where it is
  /// counted, not by un-billing it.
  bool get belowCollected => isAmount && nextTotalPaisa < paidPaisa;

  bool get canSubmit => isAmount && !tooHigh && !belowCollected;
}

/// Opens the dialog for [invoice] and returns what the desk agreed, or null
/// when they backed out.
Future<AdjustPriceInput?> showAdjustPriceDialog(
  BuildContext context, {
  required Invoice invoice,
}) {
  return showDialog<AdjustPriceInput>(
    context: context,
    builder: (BuildContext context) => _AdjustPriceDialog(invoice: invoice),
  );
}

class _AdjustPriceDialog extends StatefulWidget {
  const _AdjustPriceDialog({required this.invoice});

  final Invoice invoice;

  @override
  State<_AdjustPriceDialog> createState() => _AdjustPriceDialogState();
}

class _AdjustPriceDialogState extends State<_AdjustPriceDialog> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _price;
  final TextEditingController _note = TextEditingController();
  final TextEditingController _reason = TextEditingController();
  DiscountReason? _discountReason;

  @override
  void initState() {
    super.initState();
    // Opens on the price as it stands, so the change is a single edit.
    _price = TextEditingController(
      text: rupeesFromPaisa(
        widget.invoice.subtotalPaisa - widget.invoice.discountPaisa,
      ),
    );
  }

  @override
  void dispose() {
    _price.dispose();
    _note.dispose();
    _reason.dispose();
    super.dispose();
  }

  AdjustPriceFigures get _figures => AdjustPriceFigures(
    subtotalPaisa: widget.invoice.subtotalPaisa,
    currentDiscountPaisa: widget.invoice.discountPaisa,
    paidPaisa: widget.invoice.paidPaisa,
    typed: _price.text,
  );

  void _submit() {
    if (!(_form.currentState?.validate() ?? false) || !_figures.canSubmit) {
      return;
    }
    final DiscountReason? discountReason = _discountReason;
    if (discountReason == null) {
      return;
    }
    final String note = _note.text.trim();
    Navigator.of(context).pop(
      AdjustPriceInput(
        discountPaisa: _figures.discountPaisa,
        discountReason: discountReason,
        discountNote: discountReason == DiscountReason.other && note.isNotEmpty
            ? note
            : null,
        reason: _reason.text.trim(),
      ),
    );
  }

  /// The chip that matches what is written clears it, so a mis-tap costs one
  /// tap rather than a text selection on a phone at the counter.
  void _togglePreset(String preset) {
    setState(() {
      _reason.text = _reason.text.trim() == preset ? '' : preset;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? small = theme.textTheme.bodySmall;
    final TextStyle? muted = small?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final TextStyle? error = small?.copyWith(color: theme.colorScheme.error);

    final AdjustPriceFigures figures = _figures;
    final int currentDiscount = widget.invoice.discountPaisa;

    return AlertDialog(
      title: const Text('Adjust price'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'For a price agreed after the sale. The plan and what it was '
                'billed at do not change; the discount and the invoice total '
                'do, and the reason is recorded on the membership.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: Brand.spaceMd),
              TextFormField(
                key: adjustPriceFieldKey,
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'New price',
                  prefixText: 'NPR ',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: Brand.spaceXs),
              Text(
                'Billed at ${formatMoney(figures.subtotalPaisa)}'
                '${currentDiscount > 0 ? ', currently ${formatMoney(figures.currentTotalPaisa)} after ${formatMoney(currentDiscount)} off.' : '.'}'
                '${figures.isAmount && figures.moreOffPaisa > 0 ? ' Taking ${formatMoney(figures.moreOffPaisa)} more off.' : ''}',
                style: muted,
              ),
              if (figures.tooHigh)
                Padding(
                  padding: const EdgeInsets.only(top: Brand.spaceXs),
                  child: Text(
                    'A price can only come down. Charging more is a new sale, '
                    'not a correction.',
                    style: error,
                  ),
                ),
              if (figures.belowCollected)
                Padding(
                  padding: const EdgeInsets.only(top: Brand.spaceXs),
                  child: Text(
                    '${formatMoney(figures.paidPaisa)} has already been '
                    'collected. Refund the difference first.',
                    style: error,
                  ),
                ),
              const SizedBox(height: Brand.spaceMd),
              PickerField<DiscountReason>(
                key: adjustPriceReasonPickerKey,
                label: 'Reason for the discount',
                sheetTitle: 'Why the discount?',
                hint: 'Pick a reason',
                helperText:
                    'This prints on the invoice, beside the amount saved.',
                value: _discountReason,
                options: <PickerOption<DiscountReason>>[
                  for (final DiscountReason reason in DiscountReason.values)
                    PickerOption<DiscountReason>(
                      value: reason,
                      label: discountReasonLabel(reason),
                    ),
                ],
                onChanged: (DiscountReason? value) =>
                    setState(() => _discountReason = value),
                validator: (DiscountReason? value) =>
                    value == null ? 'Choose a reason for the discount' : null,
              ),
              if (_discountReason == DiscountReason.other) ...<Widget>[
                const SizedBox(height: Brand.spaceMd),
                TextFormField(
                  key: adjustPriceNoteFieldKey,
                  controller: _note,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Describe the reason',
                    hintText: 'Prints on the invoice',
                  ),
                  validator: (String? value) => (value?.trim().isEmpty ?? true)
                      ? 'Describe the discount reason'
                      : null,
                ),
              ],
              const SizedBox(height: Brand.spaceMd),
              Text('Reason', style: theme.textTheme.labelLarge),
              const SizedBox(height: Brand.spaceSm),
              Wrap(
                spacing: Brand.spaceSm,
                runSpacing: Brand.spaceXs,
                children: <Widget>[
                  for (final String preset in adjustPriceReasonPresets)
                    ChoiceChip(
                      label: Text(preset),
                      selected: _reason.text.trim() == preset,
                      onSelected: (_) => _togglePreset(preset),
                    ),
                ],
              ),
              const SizedBox(height: Brand.spaceSm),
              TextFormField(
                key: adjustPriceReasonFieldKey,
                controller: _reason,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Pick one above, or write your own',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
                validator: (String? value) => (value?.trim().length ?? 0) < 3
                    ? 'Say why the price is changing'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: adjustPriceSubmitKey,
          // Disabled for the two refusals the RPC would make, rather than
          // letting the desk find out after a round trip.
          onPressed: figures.canSubmit ? _submit : null,
          child: Text(
            figures.isAmount
                ? 'Set price to ${formatMoney(figures.nextTotalPaisa)}'
                : 'Set price',
          ),
        ),
      ],
    );
  }
}
