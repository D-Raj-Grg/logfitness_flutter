// The card lists' paging: a filter edit starts over from page one, scrolling
// appends, and a page that fails to load never costs the desk the rows they
// are already reading.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/cards/card_holder.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/cards/card_list_controllers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'card_test_kit.dart';

List<CardStockOverview> _cards(int count) => <CardStockOverview>[
  for (int i = 1; i <= count; i++)
    stockRow(i, cardUid: 'AAAA${i.toString().padLeft(4, '0')}'),
];

/// Holds page two until the test lets it go, so the filter can change under it.
class _SlowSecondPage extends FakeCardStockRepository {
  _SlowSecondPage(List<CardStockOverview> stock) : super(stock: stock);

  final Completer<void> release = Completer<void>();

  @override
  Future<CardPage<CardStockOverview>> listCardStock(
    CardStockListQuery query,
  ) async {
    if (query.page == 2) {
      await release.future;
    }
    return super.listCardStock(query);
  }
}

void main() {
  group('the printed-stock list', () {
    test('loads page one and says there is more', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository(
        stock: _cards(30),
      );
      final ProviderContainer container = cardContainer(stock: stock);
      container.listen(cardStockListProvider, (_, _) {});

      final CardListState<CardStockOverview> state = await container.read(
        cardStockListProvider.future,
      );

      expect(state.rows, hasLength(25));
      expect(state.total, 30);
      expect(state.hasMore, isTrue);
      expect(stock.stockQueries.single.page, 1);
    });

    test('loadMore appends the next page, once', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository(
        stock: _cards(30),
      );
      final ProviderContainer container = cardContainer(stock: stock);
      container.listen(cardStockListProvider, (_, _) {});
      await container.read(cardStockListProvider.future);

      final CardStockList list = container.read(cardStockListProvider.notifier);
      // A fling at the bottom fires the listener more than once.
      await Future.wait(<Future<void>>[list.loadMore(), list.loadMore()]);
      await list.loadMore();

      final CardListState<CardStockOverview> state = container
          .read(cardStockListProvider)
          .value!;
      expect(state.rows, hasLength(30));
      expect(state.rows.last.cardNo, 30);
      expect(state.hasMore, isFalse);
      expect(
        stock.stockQueries.map((CardStockListQuery q) => q.page),
        <int>[1, 2],
        reason: 'two loadMores in flight, and one after the end, fetch once',
      );
    });

    test('a page that fails keeps the rows on screen and says why', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository(
        stock: _cards(30),
      );
      final ProviderContainer container = cardContainer(stock: stock);
      container.listen(cardStockListProvider, (_, _) {});
      await container.read(cardStockListProvider.future);

      stock.readError = const PostgrestException(
        message: 'timeout',
        code: '57014',
      );
      await container.read(cardStockListProvider.notifier).loadMore();

      final CardListState<CardStockOverview> state = container
          .read(cardStockListProvider)
          .value!;
      expect(state.rows, hasLength(25));
      expect(state.loadingMore, isFalse);
      expect(state.appendFailure, isA<AppFailure>());
      expect(state.hasMore, isTrue, reason: 'it can be tried again');
    });

    test('a filter edit starts over from page one', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository(
        stock: _cards(30),
      );
      final ProviderContainer container = cardContainer(stock: stock);
      container.listen(cardStockListProvider, (_, _) {});
      await container.read(cardStockListProvider.future);
      await container.read(cardStockListProvider.notifier).loadMore();
      expect(stock.stockQueries.last.page, 2);

      container
          .read(cardStockQueryProvider.notifier)
          .setStatus(CardStockFilter.lost);
      final CardListState<CardStockOverview> state = await container.read(
        cardStockListProvider.future,
      );

      expect(stock.stockQueries.last.status, CardStockFilter.lost);
      expect(stock.stockQueries.last.page, 1);
      expect(state.page, 1);
    });

    test(
      'a page that comes back after the filter moved on is dropped',
      () async {
        final _SlowSecondPage stock = _SlowSecondPage(_cards(30));
        final ProviderContainer container = cardContainer(stock: stock);
        container.listen(cardStockListProvider, (_, _) {});
        await container.read(cardStockListProvider.future);

        final Future<void> append = container
            .read(cardStockListProvider.notifier)
            .loadMore();
        // The desk narrows the list while page two of the old one is in flight.
        container.read(cardStockQueryProvider.notifier).setQuery('0004');
        final CardListState<CardStockOverview> fresh = await container.read(
          cardStockListProvider.future,
        );
        stock.release.complete();
        await append;

        final CardListState<CardStockOverview> state = container
            .read(cardStockListProvider)
            .value!;
        expect(state.page, fresh.page);
        expect(state.rows, hasLength(fresh.rows.length));
      },
    );

    test(
      'a page that comes back after the list was re-read is dropped',
      () async {
        // A write succeeds while page two is in flight: the filter has not
        // moved, but the page belongs to the list that was just thrown away.
        final _SlowSecondPage stock = _SlowSecondPage(_cards(30));
        final ProviderContainer container = cardContainer(stock: stock);
        container.listen(cardStockListProvider, (_, _) {});
        await container.read(cardStockListProvider.future);

        final Future<void> append = container
            .read(cardStockListProvider.notifier)
            .loadMore();
        container.invalidate(cardStockListProvider);
        await container.read(cardStockListProvider.future);
        stock.release.complete();
        await append;
        await Future<void>.delayed(Duration.zero);

        final CardListState<CardStockOverview> state = container
            .read(cardStockListProvider)
            .value!;
        expect(state.page, 1);
        expect(state.rows, hasLength(kCardPageSize));
        expect(state.loadingMore, isFalse);
      },
    );

    test('a search is trimmed, and the same search is not a new query', () {
      final ProviderContainer container = cardContainer();
      final CardStockQuery query = container.read(
        cardStockQueryProvider.notifier,
      );

      query.setQuery('  0004 ');
      final CardStockListQuery first = container.read(cardStockQueryProvider);
      query.setQuery('0004');

      expect(first.q, '0004');
      expect(
        identical(container.read(cardStockQueryProvider), first),
        isTrue,
        reason: 'a new object would refetch the list for nothing',
      );
    });

    test(
      'a read that is refused is an error state, not an empty list',
      () async {
        final FakeCardStockRepository stock = FakeCardStockRepository()
          ..readError = const PostgrestException(
            message: 'denied',
            code: '42501',
          );
        final ProviderContainer container = cardContainer(stock: stock);
        container.listen(cardStockListProvider, (_, _) {});

        // The real repository maps this to an `AppFailure` on the way out
        // (`guardFailures`); the list screen maps whatever it holds again, so
        // either way the refusal is a refusal and not an empty list.
        await expectLater(
          container.read(cardStockListProvider.future),
          throwsA(predicate((Object e) => mapError(e).isRefusal)),
        );
      },
    );
  });

  group('the cards-in-use list', () {
    test('loads, and a status filter reaches the repository', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository(
        holders: <CardHolder>[holderRow('1', 'Sita Rai')],
      );
      final ProviderContainer container = cardContainer(stock: stock);
      container.listen(cardHolderListProvider, (_, _) {});
      await container.read(cardHolderListProvider.future);

      container
          .read(cardHolderQueryProvider.notifier)
          .setStatus(CardHolderFilter.none);
      await container.read(cardHolderListProvider.future);

      expect(stock.holderQueries.map((q) => q.status), <CardHolderFilter>[
        CardHolderFilter.all,
        CardHolderFilter.none,
      ]);
    });
  });
}
