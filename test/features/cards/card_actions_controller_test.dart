// The card writes: what is checked before a round trip, what is sent, what the
// desk is told, and -- the part the console got wrong on 2026-09-07 -- what
// happens when the database refuses.
//
// A refusal must reach the screen in the database's own words, and nothing the
// desk was looking at may move: the lists are refreshed on success only.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/cards/card_actions_controller.dart';
import 'package:logfitness_flutter/features/cards/card_list_controllers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'card_test_kit.dart';

ProviderContainer _container(FakeCardStockRepository stock) =>
    cardContainer(stock: stock);

void main() {
  group('linkChip', () {
    test('sends the number and the chip as the RPC stores it', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      final ProviderContainer container = _container(stock);

      // Readers and phones print `04:a3:1b:2c`; the column holds `04A31B2C`.
      final CardActionOutcome outcome = await container
          .read(cardActionsProvider.notifier)
          .linkChip(cardNo: 4, cardUid: '04:a3:1b:2c');

      expect(outcome, isA<CardActionSucceeded>());
      expect(
        (outcome as CardActionSucceeded).message,
        'Chip linked to NO. 0004.',
      );
      expect(stock.links, <Map<String, Object?>>[
        <String, Object?>{'cardNo': 4, 'cardUid': '04A31B2C'},
      ]);
    });

    test(
      'a UID that cannot be a chip is a sentence, not a round trip',
      () async {
        final FakeCardStockRepository stock = FakeCardStockRepository();
        final ProviderContainer container = _container(stock);

        final CardActionOutcome outcome = await container
            .read(cardActionsProvider.notifier)
            .linkChip(cardNo: 4, cardUid: '12');

        expect(outcome, isA<CardActionFailed>());
        expect(
          (outcome as CardActionFailed).failure.message,
          'A card number is 8 to 20 characters, using 0-9 and A-F.',
        );
        expect(stock.links, isEmpty);
      },
    );

    test(
      '"That chip is card 0007" reaches the desk as the database wrote it',
      () async {
        final FakeCardStockRepository stock = FakeCardStockRepository()
          ..writeError = const PostgrestException(
            message: 'That chip is card 0007',
            code: '23505',
          );
        final ProviderContainer container = _container(stock);

        final CardActionOutcome outcome = await container
            .read(cardActionsProvider.notifier)
            .linkChip(cardNo: 4, cardUid: '04A31B2C');

        expect(
          (outcome as CardActionFailed).failure.message,
          'That chip is card 0007',
        );
      },
    );
  });

  group('assign', () {
    test(
      'sends the chip only when one is given, and the replace flag',
      () async {
        final FakeCardStockRepository stock = FakeCardStockRepository();
        final ProviderContainer container = _container(stock);
        final CardActions actions = container.read(
          cardActionsProvider.notifier,
        );

        final CardActionOutcome plain = await actions.assign(
          memberId: 'm-1',
          cardNo: 4,
        );
        final CardActionOutcome withChip = await actions.assign(
          memberId: 'm-1',
          cardNo: 5,
          cardUid: '04:a3:1b:2c',
          replace: true,
        );

        expect((plain as CardActionSucceeded).message, 'NO. 0004 assigned.');
        expect(withChip, isA<CardActionSucceeded>());
        expect(stock.assigns, <Map<String, Object?>>[
          <String, Object?>{
            'memberId': 'm-1',
            'cardNo': 4,
            'cardUid': null,
            'replace': false,
          },
          <String, Object?>{
            'memberId': 'm-1',
            'cardNo': 5,
            'cardUid': '04A31B2C',
            'replace': true,
          },
        ]);
      },
    );

    test('a card with no chip says so in the database\'s words', () async {
      // The sentence the RPC raises; the sheet's refusal copy is this, verbatim.
      const String sentence =
          'Card 0004 has no chip linked yet. Tap it on a reader or type its UID.';
      final FakeCardStockRepository stock = FakeCardStockRepository()
        ..writeError = const PostgrestException(
          message: sentence,
          code: '23514',
        );
      final ProviderContainer container = _container(stock);

      final CardActionOutcome outcome = await container
          .read(cardActionsProvider.notifier)
          .assign(memberId: 'm-1', cardNo: 4);

      final AppFailure failure = (outcome as CardActionFailed).failure;
      expect(failure.message, sentence);
      expect(failure.kind, FailureKind.invalid);
    });

    test(
      'another branch\'s member is a refusal, and the lists do not move',
      () async {
        final FakeCardStockRepository stock = FakeCardStockRepository(
          stock: <CardStockOverview>[stockRow(4, cardUid: '04A31B2C')],
        );
        final ProviderContainer container = _container(stock);
        // Both lists on screen, as they are in the shell.
        container.listen(cardStockListProvider, (_, _) {});
        container.listen(cardHolderListProvider, (_, _) {});
        await container.read(cardStockListProvider.future);
        await container.read(cardHolderListProvider.future);
        expect(stock.stockQueries, hasLength(1));
        expect(stock.holderQueries, hasLength(1));

        // `assign_member_card` is security invoker: the member_cards insert policy
        // refuses a branch the manager does not work at.
        stock.writeError = const PostgrestException(
          message: 'new row violates row-level security policy',
          code: '42501',
        );
        final CardActionOutcome outcome = await container
            .read(cardActionsProvider.notifier)
            .assign(memberId: 'm-other-branch', cardNo: 4);

        expect(outcome, isA<CardActionFailed>());
        expect((outcome as CardActionFailed).isRefusal, isTrue);
        // The console's refusal sentence, not a crash and not "something went
        // wrong".
        expect(
          outcome.failure.message,
          'The database refused that. It is outside the branches or the role '
          'you are assigned to.',
        );
        // Nothing was re-read, and so nothing could have dropped the row. An
        // invalidated list re-reads on the next turn of the event loop, so give
        // it one: asserting straight away would pass for a controller that
        // does invalidate.
        await Future<void>.delayed(Duration.zero);
        expect(stock.stockQueries, hasLength(1));
        expect(stock.holderQueries, hasLength(1));
        expect(
          container.read(cardStockListProvider).value!.rows.single.cardNo,
          4,
        );
      },
    );

    test('success re-reads both lists', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository(
        stock: <CardStockOverview>[stockRow(4, cardUid: '04A31B2C')],
      );
      final ProviderContainer container = _container(stock);
      container.listen(cardStockListProvider, (_, _) {});
      container.listen(cardHolderListProvider, (_, _) {});
      await container.read(cardStockListProvider.future);
      await container.read(cardHolderListProvider.future);

      await container
          .read(cardActionsProvider.notifier)
          .assign(memberId: 'm-1', cardNo: 4);
      await container.read(cardStockListProvider.future);
      await container.read(cardHolderListProvider.future);

      expect(stock.stockQueries, hasLength(2));
      expect(stock.holderQueries, hasLength(2));
    });

    test('a second press while one is saving is refused, not queued', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      final ProviderContainer container = _container(stock);
      final CardActions actions = container.read(cardActionsProvider.notifier);

      final Future<CardActionOutcome> first = actions.assign(
        memberId: 'm-1',
        cardNo: 4,
      );
      final CardActionOutcome second = await actions.assign(
        memberId: 'm-1',
        cardNo: 4,
      );
      await first;

      expect(second, isA<CardActionFailed>());
      expect(stock.assigns, hasLength(1));
    });
  });

  group('setStatus', () {
    test('lost and retired need a reason before anything is sent', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      final ProviderContainer container = _container(stock);
      final CardActions actions = container.read(cardActionsProvider.notifier);

      final CardActionOutcome lost = await actions.setStatus(
        cardNo: 4,
        status: CardStockStatus.lost,
        reason: '   ',
      );
      final CardActionOutcome retired = await actions.setStatus(
        cardNo: 4,
        status: CardStockStatus.retired,
      );

      expect(
        (lost as CardActionFailed).failure.message,
        'Say why the card is being marked lost',
      );
      expect(
        (retired as CardActionFailed).failure.message,
        'Say why the card is being marked retired',
      );
      expect(stock.statuses, isEmpty);
    });

    test('a reason over 500 characters is refused', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      final ProviderContainer container = _container(stock);

      final CardActionOutcome outcome = await container
          .read(cardActionsProvider.notifier)
          .setStatus(
            cardNo: 4,
            status: CardStockStatus.lost,
            reason: 'x' * 501,
          );

      expect(
        (outcome as CardActionFailed).failure.message,
        'Keep the reason to 500 characters',
      );
      expect(stock.statuses, isEmpty);
    });

    test('sends the trimmed reason, and says what happened', () async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      final ProviderContainer container = _container(stock);
      final CardActions actions = container.read(cardActionsProvider.notifier);

      final CardActionOutcome lost = await actions.setStatus(
        cardNo: 4,
        status: CardStockStatus.lost,
        reason: '  Not returned at leaving ',
      );
      final CardActionOutcome found = await actions.setStatus(
        cardNo: 4,
        status: CardStockStatus.free,
      );

      expect((lost as CardActionSucceeded).message, 'NO. 0004 marked lost.');
      expect(
        (found as CardActionSucceeded).message,
        'NO. 0004 is back in the free pile.',
      );
      expect(stock.statuses.first['reason'], 'Not returned at leaving');
      expect(stock.statuses.last['reason'], isNull);
    });

    test('"in someone\'s hand" is the database\'s sentence, verbatim', () async {
      const String sentence =
          'Card 0004 is in someone\'s hand; revoke it first';
      final FakeCardStockRepository stock = FakeCardStockRepository()
        ..writeError = const PostgrestException(
          message: sentence,
          code: '23001',
        );
      final ProviderContainer container = _container(stock);

      final CardActionOutcome outcome = await container
          .read(cardActionsProvider.notifier)
          .setStatus(
            cardNo: 4,
            status: CardStockStatus.lost,
            reason: 'Not returned at leaving',
          );

      // `restrict_violation` has no special mapping: the unmapped path keeps the
      // database's own words, which is what the sheet shows.
      expect((outcome as CardActionFailed).failure.message, sentence);
    });
  });
}
