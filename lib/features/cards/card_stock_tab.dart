// The printed stock: every numbered card the gym owns, by the number on it.
//
// The desk finds a card by the number it is holding, so the number is the
// biggest thing in a row and the search box takes digits as the primary case
// (`cardStockSearchFilter`). Tapping a row opens what can be done to that card
// *right now* -- link its chip, hand it to a member, mark it lost, retired or
// found -- and only those, by the console's own rules
// (`card-stock-table.tsx`): a card in somebody's hand offers none of them,
// because the RPCs refuse while someone holds it.
//
// Those rules are UX. The RPCs repeat every one, and a refusal that arrives
// anyway is shown in the sheet in the database's own words.
//
// Nothing is optimistic: a write invalidates this list on success only
// (`card_actions_controller.dart`), so a card the database would not change is
// still on screen, unchanged.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/cards/assign_card_sheet.dart';
import 'package:logfitness_flutter/features/cards/card_labels.dart';
import 'package:logfitness_flutter/features/cards/card_list_controllers.dart';
import 'package:logfitness_flutter/features/cards/card_list_widgets.dart';
import 'package:logfitness_flutter/features/cards/card_member_route.dart';
import 'package:logfitness_flutter/features/common/search_view.dart';
import 'package:logfitness_flutter/features/cards/card_lookups.dart';
import 'package:logfitness_flutter/features/cards/card_widgets.dart';
import 'package:logfitness_flutter/features/cards/link_chip_sheet.dart';
import 'package:logfitness_flutter/features/cards/stock_status_sheet.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// What the desk can do to one printed card.
enum CardStockAction {
  linkChip('Link chip', Icons.link),
  assign('Assign to member', Icons.person_add_alt),
  markLost('Mark lost', Icons.report_gmailerrorred_outlined),
  markRetired('Mark retired', Icons.inventory_2_outlined),
  markFound('Mark found', Icons.undo),
  openMember('Open member', Icons.person_outline);

  const CardStockAction(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// The actions offered for [row]. Mirrors the conditions in the console's
/// `card-stock-table.tsx` row by row; see the file header for why they are
/// only UX.
List<CardStockAction> cardStockActionsFor(CardStockOverview row) {
  final bool memberHeld =
      row.holderKind == CardStockHolderKind.member && row.memberId != null;
  return <CardStockAction>[
    if (memberHeld) CardStockAction.openMember,
    // "Unlinked" is the stored status, not the effective one: a free card with
    // no chip.
    if (!row.hasChip && row.status == CardStockStatus.free)
      CardStockAction.linkChip,
    if (row.effectiveStatus ==
        CardStockEffectiveStatus.free) ...<CardStockAction>[
      CardStockAction.assign,
      CardStockAction.markLost,
      CardStockAction.markRetired,
    ],
    if (row.effectiveStatus == CardStockEffectiveStatus.lost ||
        row.effectiveStatus == CardStockEffectiveStatus.retired)
      CardStockAction.markFound,
  ];
}

class CardStockTab extends ConsumerStatefulWidget {
  const CardStockTab({super.key});

  @override
  ConsumerState<CardStockTab> createState() => _CardStockTabState();
}

class _CardStockTabState extends ConsumerState<CardStockTab> {
  late final TextEditingController _search;
  final SearchView<CardListState<CardStockOverview>> _searchView =
      SearchView<CardListState<CardStockOverview>>();

  @override
  void initState() {
    super.initState();
    // The query outlives the tab, so the box starts from it.
    _search = TextEditingController(text: ref.read(cardStockQueryProvider).q)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _search.clear();
    ref.read(cardStockQueryProvider.notifier)
      ..setQuery('')
      ..setStatus(CardStockFilter.all);
  }

  @override
  Widget build(BuildContext context) {
    final CardStockListQuery query = ref.watch(cardStockQueryProvider);
    final AsyncValue<CardListState<CardStockOverview>> listing = _searchView
        .resolve(
          value: ref.watch(cardStockListProvider),
          typed: _search.text,
          applied: query.q,
          scope: query.status,
        );
    final bool canNumber = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.numberCards);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CardSearchField(
          controller: _search,
          hint: kCardStockSearchHint,
          onSearch: ref.read(cardStockQueryProvider.notifier).setQuery,
        ),
        CardFilterChips<CardStockFilter>(
          keyPrefix: 'card-stock-filter',
          values: CardStockFilter.values,
          selected: query.status,
          label: cardStockFilterLabel,
          onSelected: ref.read(cardStockQueryProvider.notifier).setStatus,
        ),
        if (canNumber) const _PrintHint(),
        Expanded(
          child: CardListView<CardStockOverview>(
            value: listing,
            noun: 'card',
            emptyMessage: query.isFiltered
                ? 'No cards match. Try the number printed on the card, or '
                      'clear the filters.'
                : canNumber
                ? 'No printed cards yet. $kPrintCardsHint.'
                : 'No printed cards yet. A manager numbers each batch before '
                      'the print shop runs it.',
            emptyAction: query.isFiltered
                ? FilledButton.tonal(
                    onPressed: _clearFilters,
                    child: const Text('Clear filters'),
                  )
                : null,
            onLoadMore: () =>
                ref.read(cardStockListProvider.notifier).loadMore(),
            onRefresh: () => ref.read(cardStockListProvider.notifier).refresh(),
            onRetry: () => ref.invalidate(cardStockListProvider),
            itemBuilder: (BuildContext context, CardStockOverview row) =>
                _CardStockTile(
                  row: row,
                  onTap: () => _openActions(context, row),
                ),
          ),
        ),
      ],
    );
  }

  Future<void> _openActions(BuildContext context, CardStockOverview row) async {
    final List<CardStockAction> actions = cardStockActionsFor(row);
    if (actions.isEmpty) {
      return;
    }
    final CardStockAction? chosen = await showModalBottomSheet<CardStockAction>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (BuildContext sheetContext) =>
          _ActionsSheet(row: row, actions: actions),
    );
    if (chosen == null || !context.mounted) {
      return;
    }

    final String? message = await _perform(context, chosen, row);
    if (message == null || !context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs [action] on [row]. Resolves to the success message, or `null` when
  /// the desk backed out (or there is nothing to say, like opening a member).
  ///
  /// A statement `switch`, not an expression: the analyzer reads the arms of
  /// an expression as one flow, and so reads the second arm's `context` as
  /// used after the first arm's `await`.
  Future<String?> _perform(
    BuildContext context,
    CardStockAction action,
    CardStockOverview row,
  ) {
    switch (action) {
      case CardStockAction.linkChip:
        return showLinkChipSheet(context, cardNo: row.cardNo);
      case CardStockAction.assign:
        return showAssignCardSheet(
          context,
          cardNo: row.cardNo,
          needsChip: !row.hasChip,
        );
      case CardStockAction.markLost:
        return showStockStatusSheet(
          context,
          cardNo: row.cardNo,
          status: CardStockStatus.lost,
        );
      case CardStockAction.markRetired:
        return showStockStatusSheet(
          context,
          cardNo: row.cardNo,
          status: CardStockStatus.retired,
        );
      case CardStockAction.markFound:
        return showStockStatusSheet(
          context,
          cardNo: row.cardNo,
          status: CardStockStatus.free,
        );
      case CardStockAction.openMember:
        return openMemberFromCards(
          context,
          ref,
          row.memberId!,
        ).then((_) => null);
    }
  }
}

/// "Print new cards from the web console", for the people who number a run.
class _PrintHint extends ConsumerWidget {
  const _PrintHint();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int? next = ref.watch(nextFreeCardNoProvider).value;
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        0,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.print_outlined,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: Brand.spaceSm),
          Expanded(
            child: Text(
              key: const ValueKey<String>('card-print-hint'),
              next == null
                  ? kPrintCardsHint
                  : '$kPrintCardsHint. The next free number is '
                        '${formatCardNo(next)}.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardStockTile extends StatelessWidget {
  const _CardStockTile({required this.row, required this.onTap});

  final CardStockOverview row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final bool tappable = cardStockActionsFor(row).isNotEmpty;

    return InkWell(
      key: ValueKey<String>('card-stock-${row.cardNo}'),
      onTap: tappable ? onTap : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Brand.spaceMd,
            vertical: Brand.spaceSm + Brand.spaceXs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: CardNumberText(row.cardNo)),
                  CardStatusBadge(row.effectiveStatus),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                row.cardUid ?? 'Not linked',
                style: muted?.copyWith(
                  fontFamily: row.hasChip ? 'monospace' : null,
                ),
              ),
              if (_holderLine(row) != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  _holderLine(row)!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Who has it and since when -- or, for a lost or retired card, why.
  static String? _holderLine(CardStockOverview row) {
    if (row.holderKind == CardStockHolderKind.member) {
      return <String>[
        row.holderName ?? 'Member',
        if (row.memberCode != null) row.memberCode!,
        if (row.assignedAt != null) 'since ${formatDate(row.assignedAt!)}',
      ].join(' · ');
    }
    if (row.holderKind == CardStockHolderKind.staff) {
      return 'Staff';
    }
    return row.statusReason;
  }
}

class _ActionsSheet extends StatelessWidget {
  const _ActionsSheet({required this.row, required this.actions});

  final CardStockOverview row;
  final List<CardStockAction> actions;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Brand.spaceMd,
              0,
              Brand.spaceMd,
              Brand.spaceSm,
            ),
            child: Text(
              cardLabel(row.cardNo),
              style: theme.textTheme.titleLarge,
            ),
          ),
          for (final CardStockAction action in actions)
            ListTile(
              key: ValueKey<String>('card-action-${action.name}'),
              leading: Icon(action.icon),
              title: Text(action.label),
              onTap: () => Navigator.of(context).pop(action),
            ),
        ],
      ),
    );
  }
}
