// Every way a card can change must leave the two Cards lists reading the
// truth, and a write the database refused must leave them exactly as they were.
//
// This exists because the lists once went stale on the very path the lost /
// retired refusal sends the desk down: "Card 0004 is in someone's hand; revoke
// it first" -> open the member -> revoke -> back, and the row still said
// Assigned, still offering nothing but "Open member". Only the numbered assign
// refreshed them; an unnumbered assign and a revoke (both in
// `MemberAdmin`) did not. One table, every mutation, so a new one cannot be
// added without deciding what it refreshes.
//
// An invalidated list re-reads on the next turn of the event loop, so each
// check waits one turn before counting reads; counting straight away would
// pass for a controller that does invalidate.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/cards/card_actions_controller.dart';
import 'package:logfitness_flutter/features/cards/card_list_controllers.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'card_test_kit.dart';

/// One way to change a card, as the desk would reach it.
class _Mutation {
  const _Mutation(this.name, this.run);

  final String name;
  final Future<bool> Function(ProviderContainer container) run;

  @override
  String toString() => name;
}

/// `true` when the call said it succeeded.
Future<bool> _actions(
  ProviderContainer c,
  Future<CardActionOutcome> Function(CardActions actions) call,
) async =>
    (await call(c.read(cardActionsProvider.notifier))) is CardActionSucceeded;

Future<bool> _admin(
  ProviderContainer c,
  Future<MemberAdminOutcome> Function(MemberAdmin admin) call,
) async =>
    (await call(c.read(memberAdminProvider.notifier))) is MemberAdminSucceeded;

final List<_Mutation> _mutations = <_Mutation>[
  _Mutation(
    'link a chip to a printed card',
    (ProviderContainer c) => _actions(
      c,
      (CardActions a) => a.linkChip(cardNo: 4, cardUid: '04A31B2C'),
    ),
  ),
  _Mutation(
    'assign a numbered card',
    (ProviderContainer c) =>
        _actions(c, (CardActions a) => a.assign(memberId: 'm-7', cardNo: 4)),
  ),
  _Mutation(
    'assign an unnumbered card (the member admin path)',
    (ProviderContainer c) => _admin(
      c,
      (MemberAdmin a) => a.assignCard(memberId: 'm-7', cardUid: '04A31B2C'),
    ),
  ),
  _Mutation(
    'replace a member\'s card with an unnumbered one',
    (ProviderContainer c) => _admin(
      c,
      (MemberAdmin a) =>
          a.assignCard(memberId: 'm-7', cardUid: '04A31B2C', replace: true),
    ),
  ),
  _Mutation(
    'revoke a member\'s card',
    (ProviderContainer c) => _admin(
      c,
      (MemberAdmin a) => a.revokeCard(memberId: 'm-7', reason: 'Lost it'),
    ),
  ),
  _Mutation(
    'mark a card lost',
    (ProviderContainer c) => _actions(
      c,
      (CardActions a) => a.setStatus(
        cardNo: 4,
        status: CardStockStatus.lost,
        reason: 'Not returned',
      ),
    ),
  ),
  _Mutation(
    'mark a card retired',
    (ProviderContainer c) => _actions(
      c,
      (CardActions a) => a.setStatus(
        cardNo: 4,
        status: CardStockStatus.retired,
        reason: 'Chip stopped reading',
      ),
    ),
  ),
  _Mutation(
    'mark a card found',
    (ProviderContainer c) => _actions(
      c,
      (CardActions a) => a.setStatus(cardNo: 4, status: CardStockStatus.free),
    ),
  ),
];

/// Both lists on screen, as the shell keeps them, each read once.
Future<ProviderContainer> _mounted(
  FakeCardStockRepository stock,
  FakeMemberCardsRepository cards,
) async {
  final ProviderContainer container = cardContainer(
    stock: stock,
    memberCards: cards,
  );
  container.listen(cardStockListProvider, (_, _) {});
  container.listen(cardHolderListProvider, (_, _) {});
  await container.read(cardStockListProvider.future);
  await container.read(cardHolderListProvider.future);
  expect(stock.stockQueries, hasLength(1));
  expect(stock.holderQueries, hasLength(1));
  return container;
}

void main() {
  for (final _Mutation mutation in _mutations) {
    group(mutation.name, () {
      test('re-reads both lists once the database has said yes', () async {
        final FakeCardStockRepository stock = FakeCardStockRepository(
          stock: <CardStockOverview>[stockRow(4, cardUid: '04A31B2C')],
        );
        final ProviderContainer container = await _mounted(
          stock,
          FakeMemberCardsRepository(),
        );

        expect(await mutation.run(container), isTrue);
        await Future<void>.delayed(Duration.zero);

        expect(stock.stockQueries, hasLength(2), reason: 'stock list');
        expect(stock.holderQueries, hasLength(2), reason: 'in-use list');
      });

      test('re-reads nothing when the database said no', () async {
        const PostgrestException refusal = PostgrestException(
          message: 'Card 0004 is in someone\'s hand; revoke it first',
          code: '23001',
        );
        final FakeCardStockRepository stock = FakeCardStockRepository(
          stock: <CardStockOverview>[stockRow(4, cardUid: '04A31B2C')],
        )..writeError = refusal;
        final FakeMemberCardsRepository cards = FakeMemberCardsRepository()
          ..error = refusal;
        final ProviderContainer container = await _mounted(stock, cards);

        expect(await mutation.run(container), isFalse);
        await Future<void>.delayed(Duration.zero);

        expect(stock.stockQueries, hasLength(1), reason: 'stock list');
        expect(stock.holderQueries, hasLength(1), reason: 'in-use list');
      });
    });
  }
}
