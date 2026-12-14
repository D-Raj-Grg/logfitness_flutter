// Cards in use: every member who holds a card, printed or not, and the current
// members who hold none.
//
// The printed-stock list cannot answer "how many cards are out there": most
// members still carry an older chip linked straight to them before printed
// cards existed, and `card_stock` knows nothing of those
// (`member_card_holders`, `20261202120000_member_card_holders.sql`). This list
// is that answer, and its three filters are the three jobs the desk has with it
// -- swap an old card for a printed one when they visit, give a card to a
// current member who has none, and look somebody up by the number they are
// holding.
//
// A row opens the member's profile, where the card is replaced, revoked or
// assigned -- as in the console -- and a member who needs a card also gets the
// shortcut, because on a phone "open the profile, find Access card, tap it" is
// three steps the desk will not take with a queue behind it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/cards/card_holder.dart';
import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/cards/card_labels.dart';
import 'package:logfitness_flutter/features/cards/card_list_controllers.dart';
import 'package:logfitness_flutter/features/cards/card_list_widgets.dart';
import 'package:logfitness_flutter/features/cards/card_member_route.dart';
import 'package:logfitness_flutter/features/common/search_view.dart';
import 'package:logfitness_flutter/features/members/member_card_sheet.dart';
import 'package:logfitness_flutter/features/members/member_labels.dart';

class CardHoldersTab extends ConsumerStatefulWidget {
  const CardHoldersTab({super.key});

  @override
  ConsumerState<CardHoldersTab> createState() => _CardHoldersTabState();
}

class _CardHoldersTabState extends ConsumerState<CardHoldersTab> {
  late final TextEditingController _search;
  final SearchView<CardListState<CardHolder>> _searchView =
      SearchView<CardListState<CardHolder>>();

  @override
  void initState() {
    super.initState();
    // The query outlives the tab, so the box starts from it.
    _search = TextEditingController(text: ref.read(cardHolderQueryProvider).q)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _search.clear();
    ref.read(cardHolderQueryProvider.notifier)
      ..setQuery('')
      ..setStatus(CardHolderFilter.all);
  }

  @override
  Widget build(BuildContext context) {
    final CardHolderListQuery query = ref.watch(cardHolderQueryProvider);
    final AsyncValue<CardListState<CardHolder>> listing = _searchView.resolve(
      value: ref.watch(cardHolderListProvider),
      typed: _search.text,
      applied: query.q,
      scope: query.status,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CardSearchField(
          controller: _search,
          hint: kCardHolderSearchHint,
          onSearch: ref.read(cardHolderQueryProvider.notifier).setQuery,
        ),
        CardFilterChips<CardHolderFilter>(
          keyPrefix: 'card-holder-filter',
          values: CardHolderFilter.values,
          selected: query.status,
          label: cardHolderFilterLabel,
          onSelected: ref.read(cardHolderQueryProvider.notifier).setStatus,
        ),
        Expanded(
          child: CardListView<CardHolder>(
            value: listing,
            noun: 'member',
            emptyMessage: query.isFiltered
                ? 'No members match that search.'
                : 'No members hold a card yet.',
            emptyAction: query.isFiltered
                ? FilledButton.tonal(
                    onPressed: _clearFilters,
                    child: const Text('Clear filters'),
                  )
                : null,
            onLoadMore: () =>
                ref.read(cardHolderListProvider.notifier).loadMore(),
            onRefresh: () =>
                ref.read(cardHolderListProvider.notifier).refresh(),
            onRetry: () => ref.invalidate(cardHolderListProvider),
            itemBuilder: (BuildContext context, CardHolder row) => _HolderTile(
              row: row,
              onTap: () => openMemberFromCards(context, ref, row.memberId),
              onGiveCard: row.cardKind == CardHolderKind.printed
                  ? null
                  : () => _giveCard(context, row),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _giveCard(BuildContext context, CardHolder row) async {
    final String? message = await showMemberCardSheet(
      context,
      memberId: row.memberId,
      fullName: row.fullName,
      currentCardUid: row.cardUid,
    );
    if (message == null || !context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _HolderTile extends StatelessWidget {
  const _HolderTile({
    required this.row,
    required this.onTap,
    required this.onGiveCard,
  });

  final CardHolder row;
  final VoidCallback onTap;

  /// Null for a member who already holds a printed card: nothing to hand out.
  final VoidCallback? onGiveCard;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final bool none = row.cardKind == CardHolderKind.none;

    return InkWell(
      key: ValueKey<String>('card-holder-${row.memberId}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.only(
            left: Brand.spaceMd,
            top: Brand.spaceSm + Brand.spaceXs,
            bottom: Brand.spaceSm + Brand.spaceXs,
            right: Brand.spaceSm,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      row.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${row.memberCode} · ${memberStatusText(row.memberStatus)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _cardLine(row),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: muted?.copyWith(
                        color: none ? scheme.error : null,
                        fontWeight: row.cardKind == CardHolderKind.printed
                            ? FontWeight.w600
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              if (onGiveCard != null)
                TextButton(
                  key: ValueKey<String>('card-holder-give-${row.memberId}'),
                  onPressed: onGiveCard,
                  child: Text(none ? 'Assign' : 'Replace'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// "NO. 0004 · 04A31B2C · since 3 Nov 2026", "Old card, no number · ...", or
  /// "No card · assign".
  static String _cardLine(CardHolder row) {
    switch (row.cardKind) {
      case CardHolderKind.none:
        return 'No card · assign';
      case CardHolderKind.printed:
      case CardHolderKind.old:
        return <String>[
          if (row.cardKind == CardHolderKind.printed && row.cardNo != null)
            cardLabel(row.cardNo!)
          else
            cardHolderKindLabel(CardHolderKind.old),
          if (row.cardUid != null) row.cardUid!,
          if (row.cardSince != null) 'since ${formatDate(row.cardSince!)}',
        ].join(' · ');
    }
  }
}
