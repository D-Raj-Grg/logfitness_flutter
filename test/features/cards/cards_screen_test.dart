// The Cards destination, checked where it can fail in front of the desk: what
// each row offers, what a search sends, who is told to print from the console,
// and -- the part that matters most -- what happens when the database says no.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so overrides stay
// untyped literals (see `card_test_kit.dart`).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/cards/card_holder.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/cards/card_list_widgets.dart';
import 'package:logfitness_flutter/features/cards/card_stock_tab.dart';
import 'package:logfitness_flutter/features/cards/cards_screen.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'card_test_kit.dart';

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pump(
  WidgetTester tester, {
  FakeCardStockRepository? stock,
  Set<StaffCapability>? capabilities,
}) async {
  _phone(tester);
  await tester.pumpWidget(
    cardsApp(
      child: const CardsScreen(),
      stock: stock,
      capabilities: capabilities,
    ),
  );
  await tester.pumpAndSettle();
}

/// The chips scroll sideways, and the later ones start off-screen on a phone.
Future<void> _tapChip(WidgetTester tester, String key) async {
  final Finder chip = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

FakeCardStockRepository _stock() => FakeCardStockRepository(
  stock: <CardStockOverview>[
    stockRow(1),
    stockRow(2, cardUid: '04A31B2C'),
    heldRow(3),
    stockRow(
      4,
      cardUid: '04FFEE11',
      status: CardStockStatus.lost,
      statusReason: 'Not returned at leaving',
    ),
  ],
  holders: <CardHolder>[
    holderRow('1', 'Sita Rai', cardNo: 3, cardUid: '04A31B2C'),
    holderRow(
      '2',
      'Bibek Karki',
      kind: CardHolderKind.old,
      cardUid: 'BBBB0002',
    ),
    holderRow('3', 'Anjali Shrestha', kind: CardHolderKind.none),
  ],
);

void main() {
  group('what a row offers', () {
    test(
      'a free card with no chip: link it, hand it out, lose it, retire it',
      () {
        expect(cardStockActionsFor(stockRow(1)), <CardStockAction>[
          CardStockAction.linkChip,
          CardStockAction.assign,
          CardStockAction.markLost,
          CardStockAction.markRetired,
        ]);
      },
    );

    test(
      'a free card with its chip linked does not offer to link it again',
      () {
        expect(
          cardStockActionsFor(stockRow(2, cardUid: '04A31B2C')),
          <CardStockAction>[
            CardStockAction.assign,
            CardStockAction.markLost,
            CardStockAction.markRetired,
          ],
        );
      },
    );

    test('a card in a member\'s hand offers only their profile', () {
      // The RPCs refuse lost/retired/link while someone holds it, so the menu
      // does not dangle them. "Revoke it first" happens on the member.
      expect(cardStockActionsFor(heldRow(3)), <CardStockAction>[
        CardStockAction.openMember,
      ]);
    });

    test('a card in a staff member\'s hand offers nothing', () {
      expect(
        cardStockActionsFor(
          stockRow(
            5,
            cardUid: 'CCCC0005',
            effective: CardStockEffectiveStatus.assigned,
            holderKind: CardStockHolderKind.staff,
          ),
        ),
        isEmpty,
      );
    });

    test('lost and retired cards can be found again', () {
      // Link is offered on the stored status, which a lost card is not `free`
      // for -- so a lost card with a chip offers only "found".
      expect(
        cardStockActionsFor(
          stockRow(4, cardUid: '04FFEE11', status: CardStockStatus.lost),
        ),
        <CardStockAction>[CardStockAction.markFound],
      );
      expect(
        cardStockActionsFor(stockRow(6, status: CardStockStatus.retired)),
        <CardStockAction>[CardStockAction.markFound],
      );
    });
  });

  group('the Stock tab', () {
    testWidgets('lists every card by the number printed on it', (tester) async {
      await _pump(tester, stock: _stock());

      expect(find.text('NO. 0001'), findsOneWidget);
      expect(find.text('NO. 0004'), findsOneWidget);
      // Chip, or the honest "not yet".
      expect(find.text('Not linked'), findsOneWidget);
      expect(find.text('04A31B2C'), findsNWidgets(2));
      // Status, and who holds it.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('card-stock-3')),
          matching: find.text('Assigned'),
        ),
        findsOneWidget,
      );
      expect(find.text('Lost'), findsWidgets);
      expect(find.textContaining('Sita Rai · M00012'), findsOneWidget);
      expect(find.text('Not returned at leaving'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('card-count')), findsOneWidget);
      expect(find.text('4 cards'), findsOneWidget);
    });

    testWidgets('a number typed in searches once the typing stops', (
      tester,
    ) async {
      final FakeCardStockRepository stock = _stock();
      await _pump(tester, stock: stock);
      expect(stock.stockQueries, hasLength(1));

      await tester.enterText(
        find.byKey(const ValueKey<String>('card-search')).first,
        '4',
      );
      // Not yet: one digit at a time is how the desk reads a card, and each
      // would otherwise be a round trip.
      await tester.pump(const Duration(milliseconds: 100));
      expect(stock.stockQueries, hasLength(1));

      await tester.pump(kCardSearchDebounce);
      await tester.pumpAndSettle();

      expect(stock.stockQueries.last.q, '4');
      expect(stock.stockQueries.last.page, 1);
    });

    testWidgets('a filter chip narrows the list', (tester) async {
      final FakeCardStockRepository stock = _stock();
      await _pump(tester, stock: stock);

      await _tapChip(tester, 'card-stock-filter-unlinked');

      expect(stock.stockQueries.last.status, CardStockFilter.unlinked);
      expect(find.text('Free, no chip yet'), findsOneWidget);
    });

    testWidgets('an empty result says so, and offers to clear the filters', (
      tester,
    ) async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      await _pump(tester, stock: stock);
      expect(find.textContaining('No printed cards yet'), findsOneWidget);

      await _tapChip(tester, 'card-stock-filter-lost');

      expect(find.textContaining('No cards match'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(stock.stockQueries.last.status, CardStockFilter.all);
    });

    testWidgets('the owner and manager are told to print from the console', (
      tester,
    ) async {
      for (final StaffRole role in <StaffRole>[
        StaffRole.owner,
        StaffRole.manager,
      ]) {
        await _pump(
          tester,
          stock: _stock(),
          capabilities: capabilitiesFor(role),
        );
        expect(
          find.text(
            'Print new cards from the web console. The next free number is '
            '0131.',
          ),
          findsOneWidget,
          reason: role.wire,
        );
      }
    });

    testWidgets('the front desk is not, because it does not number cards', (
      tester,
    ) async {
      await _pump(tester, stock: _stock());

      expect(
        find.byKey(const ValueKey<String>('card-print-hint')),
        findsNothing,
      );
      expect(find.textContaining('Print new cards'), findsNothing);
    });

    testWidgets('a read that fails is a failure, not an empty list', (
      tester,
    ) async {
      final FakeCardStockRepository stock = _stock()
        ..readError = const PostgrestException(
          message: 'denied',
          code: '42501',
        );
      await _pump(tester, stock: stock);

      expect(find.byKey(refusedFailureKey), findsWidgets);
      expect(find.textContaining('No printed cards yet'), findsNothing);
    });

    testWidgets('tapping a card opens what can be done to it', (tester) async {
      await _pump(tester, stock: _stock());

      await tester.tap(find.byKey(const ValueKey<String>('card-stock-1')));
      await tester.pumpAndSettle();

      expect(find.text('Link chip'), findsOneWidget);
      expect(find.text('Assign to member'), findsOneWidget);
      expect(find.text('Mark lost'), findsOneWidget);
      expect(find.text('Mark retired'), findsOneWidget);
      expect(find.text('Mark found'), findsNothing);
    });

    testWidgets('marking a card lost wants a reason, and sends it', (
      tester,
    ) async {
      final FakeCardStockRepository stock = _stock();
      await _pump(tester, stock: stock);

      await tester.tap(find.byKey(const ValueKey<String>('card-stock-2')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('card-action-markLost')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mark NO. 0002 as lost?'), findsOneWidget);
      FilledButton submit() => tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('stock-status-submit')),
      );
      expect(submit().onPressed, isNull, reason: 'no reason, no button');

      await tester.enterText(
        find.byKey(const ValueKey<String>('stock-status-reason')),
        'Not returned at leaving',
      );
      await tester.pump();
      expect(submit().onPressed, isNotNull);
      await tester.tap(
        find.byKey(const ValueKey<String>('stock-status-submit')),
      );
      await tester.pumpAndSettle();

      expect(stock.statuses, hasLength(1));
      expect(stock.statuses.single['cardNo'], 2);
      expect(stock.statuses.single['status'], CardStockStatus.lost);
      expect(stock.statuses.single['reason'], 'Not returned at leaving');
      expect(find.text('NO. 0002 marked lost.'), findsOneWidget);
      // And the list was read again.
      expect(stock.stockQueries.length, greaterThan(1));
    });

    testWidgets(
      'a refusal is shown in the sheet in the database\'s words, and the row '
      'stays where it was',
      (tester) async {
        const String sentence =
            'Card 0002 is in someone\'s hand; revoke it first';
        final FakeCardStockRepository stock = _stock();
        await _pump(tester, stock: stock);

        await tester.tap(find.byKey(const ValueKey<String>('card-stock-2')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('card-action-markRetired')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('stock-status-reason')),
          'Chip stopped reading',
        );
        await tester.pump();
        // Somebody took it between the list loading and the press.
        stock.writeError = const PostgrestException(
          message: sentence,
          code: '23001',
        );
        final int readsBefore = stock.stockQueries.length;
        await tester.tap(
          find.byKey(const ValueKey<String>('stock-status-submit')),
        );
        await tester.pumpAndSettle();

        expect(find.text(sentence), findsOneWidget);
        expect(find.byKey(failureViewKey), findsOneWidget);
        // Still open, still retryable, nothing re-read.
        expect(find.text('Retire NO. 0002?'), findsOneWidget);
        expect(stock.stockQueries.length, readsBefore);
      },
    );

    testWidgets('a refusal for the role is the console\'s refusal sentence', (
      tester,
    ) async {
      final FakeCardStockRepository stock = _stock();
      await _pump(tester, stock: stock);
      await tester.tap(find.byKey(const ValueKey<String>('card-stock-4')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('card-action-markFound')),
      );
      await tester.pumpAndSettle();
      stock.writeError = const PostgrestException(
        message: 'Only front desk, managers and owners can change card status',
        code: '42501',
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('stock-status-submit')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(refusedFailureKey), findsOneWidget);
      expect(
        find.text(
          'The database refused that. It is outside the branches or the role '
          'you are assigned to.',
        ),
        findsOneWidget,
      );
    });
  });

  group('the In use tab', () {
    Future<void> openInUse(
      WidgetTester tester,
      FakeCardStockRepository stock,
    ) async {
      await _pump(tester, stock: stock);
      await tester.tap(find.byKey(const ValueKey<String>('cards-tab-in-use')));
      await tester.pumpAndSettle();
    }

    testWidgets('says what card each member holds, or that they have none', (
      tester,
    ) async {
      await openInUse(tester, _stock());

      expect(find.text('Sita Rai'), findsOneWidget);
      expect(find.textContaining('NO. 0003 · 04A31B2C'), findsOneWidget);
      expect(
        find.textContaining('Old card, no number · BBBB0002'),
        findsOneWidget,
      );
      expect(find.text('No card · assign'), findsOneWidget);
      expect(find.text('3 members'), findsOneWidget);
    });

    testWidgets('only a member who needs a card is offered one', (
      tester,
    ) async {
      await openInUse(tester, _stock());

      expect(
        find.byKey(const ValueKey<String>('card-holder-give-1')),
        findsNothing,
        reason: 'Sita already holds a printed card',
      );
      expect(find.text('Replace'), findsOneWidget);
      expect(find.text('Assign'), findsOneWidget);
    });

    testWidgets('a filter reaches the repository by the console\'s name', (
      tester,
    ) async {
      final FakeCardStockRepository stock = _stock();
      await openInUse(tester, stock);

      await _tapChip(tester, 'card-holder-filter-none');

      expect(stock.holderQueries.last.status, CardHolderFilter.none);
    });

    testWidgets('"Assign" opens the member\'s card sheet', (tester) async {
      await openInUse(tester, _stock());

      await tester.tap(
        find.byKey(const ValueKey<String>('card-holder-give-3')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Assign a card'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('member-card-no')),
        findsOneWidget,
      );
    });
  });

  group('refresh on open', () {
    testWidgets('arriving on Cards reads both lists again', (tester) async {
      final FakeCardStockRepository stock = _stock();
      await _pump(tester, stock: stock);
      final int stockReads = stock.stockQueries.length;

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(CardsScreen)),
      );
      final FakeActiveDestination active =
          container.read(activeStaffDestinationProvider.notifier)
              as FakeActiveDestination;

      // Some other destination: nothing to do with cards.
      active.go('visitors');
      await tester.pumpAndSettle();
      expect(stock.stockQueries.length, stockReads);

      active.go('cards');
      await tester.pumpAndSettle();
      expect(stock.stockQueries.length, stockReads + 1);

      // Staying on it is not a reason to read again.
      active.go('cards');
      await tester.pumpAndSettle();
      expect(stock.stockQueries.length, stockReads + 1);
    });
  });

  group('the lists stay true after a change made on the way', () {
    Future<void> openInUse(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey<String>('cards-tab-in-use')));
      await tester.pumpAndSettle();
    }

    testWidgets('giving an unnumbered card from the In use tab', (
      tester,
    ) async {
      final FakeCardStockRepository stock = _stock();
      final FakeMemberCardsRepository cards = FakeMemberCardsRepository();
      _phone(tester);
      await tester.pumpWidget(
        cardsApp(
          child: const CardsScreen(),
          stock: stock,
          memberCards: cards,
          scans: <UnassignedCardScan>[scan('s1', '04ABCDEF')],
        ),
      );
      await tester.pumpAndSettle();
      await openInUse(tester);
      final int stockReads = stock.stockQueries.length;
      final int holderReads = stock.holderQueries.length;

      await tester.tap(
        find.byKey(const ValueKey<String>('card-holder-give-3')),
      );
      await tester.pumpAndSettle();
      final Finder assign = find.byKey(
        const ValueKey<String>('member-card-assign'),
      );
      await tester.ensureVisible(assign);
      await tester.pumpAndSettle();
      await tester.tap(assign);
      await tester.pumpAndSettle();

      expect(cards.assigned.single['cardUid'], '04ABCDEF');
      expect(stock.holderQueries.length, holderReads + 1);
      expect(stock.stockQueries.length, stockReads + 1);
      expect(find.text('Card 04ABCDEF assigned'), findsOneWidget);
    });

    testWidgets('coming back from a member opened on the In use tab', (
      tester,
    ) async {
      final FakeCardStockRepository stock = _stock();
      await _pump(tester, stock: stock);
      await openInUse(tester);
      final int stockReads = stock.stockQueries.length;
      final int holderReads = stock.holderQueries.length;

      await tester.tap(find.byKey(const ValueKey<String>('card-holder-1')));
      await tester.pumpAndSettle();
      expect(find.byType(MemberDetailScreen), findsOneWidget);
      // Nothing yet: the desk is still over there.
      expect(stock.holderQueries.length, holderReads);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(MemberDetailScreen), findsNothing);
      expect(stock.holderQueries.length, holderReads + 1);
      expect(stock.stockQueries.length, stockReads + 1);
    });

    testWidgets(
      'coming back from "Open member": the revoke-it-first path ends with the '
      'card free and "Mark lost" on offer',
      (tester) async {
        final FakeCardStockRepository stock = _stock();
        await _pump(tester, stock: stock);

        await tester.tap(find.byKey(const ValueKey<String>('card-stock-3')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('card-action-openMember')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(MemberDetailScreen), findsOneWidget);

        // Over on the profile, the card is revoked: the database now calls it
        // free.
        stock.stock = <CardStockOverview>[stockRow(3, cardUid: '04A31B2C')];
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('card-stock-3')));
        await tester.pumpAndSettle();
        expect(find.text('Mark lost'), findsOneWidget);
        expect(find.text('Open member'), findsNothing);
      },
    );
  });
}
