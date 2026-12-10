// The cards screen's read side: the printed-stock list and the cards-in-use
// list, each a filter the desk edits and a page of rows the database owns.
//
// Kept apart for the reason the visitor log keeps them apart
// (`visitor_list_controller.dart`): changing a filter re-queries from page one,
// because page 3 of the old filter has nothing to do with page 3 of the new
// one, while scrolling appends without disturbing the filter. The two lists
// share one paging implementation ([_PagedCardList]) because everything but
// the query type and the repository call is the same, and a paging bug fixed
// in one copy is the classic way the other keeps it.
//
// Nothing here is optimistic. A write elsewhere (`card_actions_controller.dart`)
// invalidates these on success only, so a card the database refused to change
// is still on screen, unchanged, with the refusal beside it -- the console's
// 2026-09-07 bug in reverse.
//
// Widgets call controllers; controllers call repositories (PLANNING.md §6).
// Declared by hand rather than with `@riverpod`, like `branch_scope.dart`, to
// stay out of the codegen graph.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/cards/card_holder.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';

/// What a list renders: the rows loaded so far, and whether asking for more is
/// worth doing.
class CardListState<T> {
  const CardListState({
    required this.rows,
    required this.total,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
    this.appendFailure,
  });

  final List<T> rows;

  /// The count the database reports for the whole filter, not the number
  /// loaded: "Showing 25 of 131" needs both.
  final int total;
  final int page;
  final bool hasMore;

  /// True while a `loadMore` is in flight. Distinct from the notifier's own
  /// `AsyncValue.loading`, which means the *first* page is loading.
  final bool loadingMore;

  /// Set when fetching the *next* page failed. The rows already on screen
  /// stay -- blanking a list someone is reading because page four timed out is
  /// worse than leaving it and saying so -- and the screen shows this and
  /// offers a retry, because a silently truncated list is indistinguishable
  /// from one that has ended.
  final AppFailure? appendFailure;

  CardListState<T> copyWith({
    List<T>? rows,
    int? total,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    AppFailure? appendFailure,
    bool clearAppendFailure = false,
  }) => CardListState<T>(
    rows: rows ?? this.rows,
    total: total ?? this.total,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    appendFailure: clearAppendFailure
        ? null
        : (appendFailure ?? this.appendFailure),
  );
}

/// The shared paging: first page on build, `loadMore` appends, `refresh`
/// starts over. [Q] is the query value and must be replaced, not mutated, when
/// it changes -- an append that comes back after the filter moved on is told
/// apart from a current one by identity.
abstract class _PagedCardList<T, Q> extends AsyncNotifier<CardListState<T>> {
  /// The current query, watched: an edit rebuilds the list from page one.
  Q watchQuery();

  /// The current query, without subscribing. For `loadMore`.
  Q readQuery();

  Q atPage(Q query, int page);

  Future<CardPage<T>> fetch(Q query);

  /// Which read of page one this is, so a `loadMore` can tell that the list it
  /// was appending to has since been thrown away and re-read.
  int _generation = 0;

  @override
  Future<CardListState<T>> build() async {
    _generation++;
    final CardPage<T> page = await fetch(watchQuery());
    return CardListState<T>(
      rows: page.rows,
      total: page.total,
      page: page.page,
      hasMore: page.hasMore,
    );
  }

  /// Appends the next page. Does nothing when there is no more to fetch or a
  /// fetch is already in flight, so a fling at the bottom of the list cannot
  /// queue five identical requests.
  Future<void> loadMore() async {
    final CardListState<T>? current = state.value;
    // `isLoading`: the rows on screen are the last filter's while a new one is
    // being answered.
    if (state.isLoading ||
        current == null ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }

    state = AsyncValue<CardListState<T>>.data(
      current.copyWith(loadingMore: true, clearAppendFailure: true),
    );

    final Q query = readQuery();
    final int generation = _generation;
    // The filter moved on, or a write re-read the list under the same filter,
    // while this was in flight: the page belongs to a list that is gone.
    bool stale() => generation != _generation || !identical(query, readQuery());
    try {
      final CardPage<T> next = await fetch(atPage(query, current.page + 1));
      if (stale()) {
        return;
      }
      state = AsyncValue<CardListState<T>>.data(
        CardListState<T>(
          rows: <T>[...current.rows, ...next.rows],
          total: next.total,
          page: next.page,
          hasMore: next.hasMore,
        ),
      );
    } catch (error, stackTrace) {
      if (stale()) {
        return;
      }
      state = AsyncValue<CardListState<T>>.data(
        current.copyWith(
          loadingMore: false,
          appendFailure: mapError(error, stackTrace),
        ),
      );
    }
  }

  /// Re-reads from page one, keeping the filter. Pull-to-refresh.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

/// The printed-stock list's filter.
class CardStockQuery extends Notifier<CardStockListQuery> {
  @override
  CardStockListQuery build() => const CardStockListQuery();

  void setQuery(String q) {
    final String trimmed = q.trim();
    if (trimmed == state.q) {
      return;
    }
    state = state.copyWith(q: trimmed, page: 1);
  }

  void setStatus(CardStockFilter status) {
    if (status == state.status) {
      return;
    }
    state = state.copyWith(status: status, page: 1);
  }
}

final cardStockQueryProvider =
    NotifierProvider<CardStockQuery, CardStockListQuery>(CardStockQuery.new);

class CardStockList
    extends _PagedCardList<CardStockOverview, CardStockListQuery> {
  @override
  CardStockListQuery watchQuery() => ref.watch(cardStockQueryProvider);

  @override
  CardStockListQuery readQuery() => ref.read(cardStockQueryProvider);

  @override
  CardStockListQuery atPage(CardStockListQuery query, int page) =>
      query.copyWith(page: page);

  @override
  Future<CardPage<CardStockOverview>> fetch(CardStockListQuery query) =>
      ref.read(cardStockRepositoryProvider).listCardStock(query);
}

final cardStockListProvider =
    AsyncNotifierProvider.autoDispose<
      CardStockList,
      CardListState<CardStockOverview>
    >(CardStockList.new);

/// The cards-in-use list's filter.
class CardHolderQuery extends Notifier<CardHolderListQuery> {
  @override
  CardHolderListQuery build() => const CardHolderListQuery();

  void setQuery(String q) {
    final String trimmed = q.trim();
    if (trimmed == state.q) {
      return;
    }
    state = state.copyWith(q: trimmed, page: 1);
  }

  void setStatus(CardHolderFilter status) {
    if (status == state.status) {
      return;
    }
    state = state.copyWith(status: status, page: 1);
  }
}

final cardHolderQueryProvider =
    NotifierProvider<CardHolderQuery, CardHolderListQuery>(CardHolderQuery.new);

class CardHolderList extends _PagedCardList<CardHolder, CardHolderListQuery> {
  @override
  CardHolderListQuery watchQuery() => ref.watch(cardHolderQueryProvider);

  @override
  CardHolderListQuery readQuery() => ref.read(cardHolderQueryProvider);

  @override
  CardHolderListQuery atPage(CardHolderListQuery query, int page) =>
      query.copyWith(page: page);

  @override
  Future<CardPage<CardHolder>> fetch(CardHolderListQuery query) =>
      ref.read(cardStockRepositoryProvider).listCardHolders(query);
}

final cardHolderListProvider =
    AsyncNotifierProvider.autoDispose<
      CardHolderList,
      CardListState<CardHolder>
    >(CardHolderList.new);

/// Reads both Cards lists again, from page one, under the filters they have.
///
/// THE ONE PLACE THAT KNOWS THERE ARE TWO. Whatever changes a card -- a chip
/// linked, a card assigned (numbered or not), revoked, marked lost, retired or
/// found -- calls this on success, so the Stock tab and the In use tab cannot
/// disagree about who holds what. Calling it from `CardActions` alone is how
/// they went stale on the unnumbered-assign and revoke paths, which live in
/// `MemberAdmin`. A list nobody is looking at is not read: both are
/// `autoDispose`, so this costs nothing when Cards is closed.
void refreshCardLists(Ref ref) {
  ref
    ..invalidate(cardStockListProvider)
    ..invalidate(cardHolderListProvider);
}
