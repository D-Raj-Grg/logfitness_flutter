// Two small pieces every card list and sheet draws: the printed number as the
// desk reads it off the plastic, and the status badge.
//
// Colours come from the theme's scheme, never a literal (PLANNING.md §6): a
// lost card takes the error container, which is the loudest surface the theme
// defines, because "lost" is the status that means a chip somebody could be
// holding is still valid until it is retired.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';
import 'package:logfitness_flutter/features/cards/card_labels.dart';

/// "NO. 0004", as printed on the card: bold, tabular, so a column of them
/// lines up and the desk can match one against the card in their hand.
class CardNumberText extends StatelessWidget {
  const CardNumberText(this.cardNo, {this.style, super.key});

  final int cardNo;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final TextStyle base =
        style ?? Theme.of(context).textTheme.titleMedium ?? const TextStyle();
    return Text(
      cardLabel(cardNo),
      style: base.copyWith(
        fontWeight: FontWeight.w700,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
    );
  }
}

/// The status of a printed card: Assigned, Free, Lost, Retired.
class CardStatusBadge extends StatelessWidget {
  const CardStatusBadge(this.status, {super.key});

  final CardStockEffectiveStatus status;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final (Color background, Color foreground) = switch (status) {
      CardStockEffectiveStatus.assigned => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      CardStockEffectiveStatus.free => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      CardStockEffectiveStatus.lost => (
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      CardStockEffectiveStatus.retired => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Text(
          cardStockStatusLabel(status),
          style: theme.textTheme.labelMedium?.copyWith(color: foreground),
        ),
      ),
    );
  }
}

/// The frame every card bottom sheet shares: a title, a line saying what will
/// happen, and the content, scrolling above the keyboard.
///
/// Sheets here are scroll-controlled modal sheets rather than dialogs for the
/// reason `member_message_sheet.dart` gives: with a keyboard up a dialog leaves
/// the button behind it.
class CardSheetFrame extends StatelessWidget {
  const CardSheetFrame({
    required this.title,
    required this.children,
    required this.busy,
    this.description,
    super.key,
  });

  final String title;
  final String? description;
  final List<Widget> children;

  /// A write is in flight: the sheet cannot be dismissed, so its result,
  /// a refusal above all, is not lost.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return PopScope(
      canPop: !busy,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            Brand.spaceLg,
            Brand.spaceMd,
            Brand.spaceMd,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(title, style: theme.textTheme.titleLarge),
              if (description != null) ...<Widget>[
                const SizedBox(height: Brand.spaceXs),
                Text(
                  description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: Brand.spaceMd),
              ...children,
              TextButton(
                onPressed: busy ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
