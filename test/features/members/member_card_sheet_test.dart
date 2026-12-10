// Handing a member an access card, starting from the member and the number
// printed on the plastic.
//
// Three shapes of card meet in this one sheet: a numbered card whose chip is
// known (the number is the whole instruction), a numbered card whose chip is
// not linked yet (the number plus a tap), and an older card with no number
// (the tap alone, through the pre-printed-cards path). The console's wording
// under the number box is kept, and a refusal arrives in the database's words.
//
// It lives under members/ because it is the member's sheet; the fakes come from
// the cards kit, which is what it talks to.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/members/member_card_sheet.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../cards/card_test_kit.dart';

ValueKey<String> _k(String key) => ValueKey<String>(key);

Future<SheetResult> _open(
  WidgetTester tester, {
  FakeCardStockRepository? stock,
  FakeMemberCardsRepository? memberCards,
  List<UnassignedCardScan> scans = const <UnassignedCardScan>[],
  String? currentCardUid,
}) async {
  usePhone(tester);
  final SheetResult result = SheetResult();
  await tester.pumpWidget(
    cardsApp(
      stock: stock,
      memberCards: memberCards,
      scans: scans,
      child: sheetLauncher(
        (BuildContext context) => showMemberCardSheet(
          context,
          memberId: 'm-7',
          fullName: 'Sita Rai',
          currentCardUid: currentCardUid,
        ),
        result,
      ),
    ),
  );
  await tester.tap(find.byKey(_k('open-sheet')));
  await tester.pumpAndSettle();
  return result;
}

Future<void> _type(WidgetTester tester, String number) async {
  await tester.enterText(find.byKey(_k('member-card-no')), number);
  await tester.pumpAndSettle();
}

FilledButton _assign(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(_k('member-card-assign')));

Future<void> _press(WidgetTester tester) async {
  final Finder button = find.byKey(_k('member-card-assign'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('with no printed number', () {
    testWidgets('says so, and works from the taps alone, as before', (
      tester,
    ) async {
      final FakeMemberCardsRepository cards = FakeMemberCardsRepository();
      final SheetResult result = await _open(
        tester,
        memberCards: cards,
        scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
      );

      expect(
        find.text('Leave blank for a card with no printed number.'),
        findsOneWidget,
      );
      expect(find.text('Recent unknown cards'), findsOneWidget);
      await _press(tester);

      // The older path: uid only, not the numbered-card RPC.
      expect(cards.assigned, <Map<String, Object?>>[
        <String, Object?>{
          'memberId': 'm-7',
          'cardUid': '04A31B2C',
          'replace': false,
        },
      ]);
      expect(result.message, 'Card 04A31B2C assigned');
    });

    testWidgets('has nothing to send until a chip is picked or typed', (
      tester,
    ) async {
      await _open(tester);

      expect(_assign(tester).onPressed, isNull);
    });
  });

  group('with a printed number', () {
    testWidgets('a card whose chip is known needs nothing more', (
      tester,
    ) async {
      final FakeCardStockRepository stock = FakeCardStockRepository(
        stock: <CardStockOverview>[stockRow(4, cardUid: '04A31B2C')],
      );
      final FakeMemberCardsRepository cards = FakeMemberCardsRepository();
      final SheetResult result = await _open(
        tester,
        stock: stock,
        memberCards: cards,
        scans: <UnassignedCardScan>[scan('s1', '04FFEE11')],
      );

      await _type(tester, '4');

      expect(find.text('NO. 0004 · free · chip linked'), findsOneWidget);
      // No tap wanted: the number is the whole instruction.
      expect(find.text('Recent unknown cards'), findsNothing);
      expect(_assign(tester).onPressed, isNotNull);
      await _press(tester);

      expect(stock.assigns, <Map<String, Object?>>[
        <String, Object?>{
          'memberId': 'm-7',
          'cardNo': 4,
          'cardUid': null,
          'replace': false,
        },
      ]);
      expect(cards.assigned, isEmpty, reason: 'not the uid-only path');
      expect(result.message, 'NO. 0004 assigned.');
    });

    testWidgets('a card with no chip yet also wants a tap, and sends it', (
      tester,
    ) async {
      final FakeCardStockRepository stock = FakeCardStockRepository(
        stock: <CardStockOverview>[stockRow(4)],
      );
      await _open(
        tester,
        stock: stock,
        scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
      );

      await _type(tester, '0004');

      expect(
        find.text(
          'NO. 0004 has no chip linked yet — tap it on a reader or type its UID',
        ),
        findsOneWidget,
      );
      expect(find.text('Recent unknown cards'), findsOneWidget);
      await _press(tester);

      expect(stock.assigns.single['cardNo'], 4);
      expect(stock.assigns.single['cardUid'], '04A31B2C');
    });

    testWidgets('a number that is not a card is said so, and cannot be sent', (
      tester,
    ) async {
      await _open(
        tester,
        stock: FakeCardStockRepository(
          stock: <CardStockOverview>[stockRow(4, cardUid: '04A31B2C')],
        ),
      );

      await _type(tester, '99');

      expect(find.text('No card numbered 0099'), findsOneWidget);
      expect(_assign(tester).onPressed, isNull);
    });

    testWidgets('something that is not a number is told the range', (
      tester,
    ) async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      await _open(tester, stock: stock);

      await _type(tester, 'abc');

      expect(
        find.text('Enter the number printed on the card (1–9999)'),
        findsOneWidget,
      );
      expect(_assign(tester).onPressed, isNull);
      expect(stock.lookups, isEmpty, reason: 'nothing to look up');
    });

    testWidgets(
      'a card in somebody\'s hand is shown as a problem and blocked',
      (tester) async {
        await _open(
          tester,
          stock: FakeCardStockRepository(
            stock: <CardStockOverview>[heldRow(4)],
          ),
        );

        await _type(tester, '4');

        expect(
          find.text('NO. 0004 · held by Sita Rai (M00012)'),
          findsOneWidget,
        );
        expect(_assign(tester).onPressed, isNull);
      },
    );

    testWidgets('a lost card is blocked too', (tester) async {
      await _open(
        tester,
        stock: FakeCardStockRepository(
          stock: <CardStockOverview>[
            stockRow(4, cardUid: '04A31B2C', status: CardStockStatus.lost),
          ],
        ),
      );

      await _type(tester, '4');

      expect(find.text('NO. 0004 · marked lost'), findsOneWidget);
      expect(_assign(tester).onPressed, isNull);
    });

    testWidgets('a lookup that fails is not mistaken for "no such card"', (
      tester,
    ) async {
      final FakeCardStockRepository stock = FakeCardStockRepository()
        ..readError = const PostgrestException(message: 'no', code: '42501');
      await _open(tester, stock: stock);

      await _type(tester, '4');

      expect(find.text('No card numbered 0004'), findsNothing);
      // The refusal is the sentence under the box: nothing is known about the
      // card, so nothing is guessed and the button stays off.
      expect(
        find.text(
          'The database refused that. It is outside the branches or the role '
          'you are assigned to.',
        ),
        findsOneWidget,
      );
      expect(_assign(tester).onPressed, isNull);
    });
  });

  group('replacing the card they hold', () {
    testWidgets('says what stops working, and replaces', (tester) async {
      final FakeCardStockRepository stock = FakeCardStockRepository(
        stock: <CardStockOverview>[stockRow(4, cardUid: '04A31B2C')],
      );
      await _open(tester, stock: stock, currentCardUid: 'BBBB0002');

      expect(find.text('Replace access card'), findsOneWidget);
      expect(
        find.textContaining('Card BBBB0002 stops working the moment'),
        findsOneWidget,
      );
      await _type(tester, '4');
      await _press(tester);

      expect(stock.assigns.single['replace'], isTrue);
    });

    testWidgets('and the older path replaces too', (tester) async {
      final FakeMemberCardsRepository cards = FakeMemberCardsRepository();
      await _open(
        tester,
        memberCards: cards,
        scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
        currentCardUid: 'BBBB0002',
      );

      await _press(tester);

      expect(cards.assigned.single['replace'], isTrue);
    });
  });

  group('when the database says no', () {
    testWidgets('a numbered card: its sentence, as written, inside the sheet', (
      tester,
    ) async {
      const String sentence =
          'Card 0004 is in someone\'s hand; revoke it first';
      final FakeCardStockRepository stock =
          FakeCardStockRepository(
              stock: <CardStockOverview>[stockRow(4, cardUid: '04A31B2C')],
            )
            ..writeError = const PostgrestException(
              message: sentence,
              code: '23001',
            );
      final SheetResult result = await _open(tester, stock: stock);

      await _type(tester, '4');
      await _press(tester);

      expect(find.text(sentence), findsOneWidget);
      expect(find.byKey(failureViewKey), findsOneWidget);
      expect(result.closed, isFalse);
      expect(_assign(tester).onPressed, isNotNull);
    });

    testWidgets('a numbered card with no chip: that sentence, too', (
      tester,
    ) async {
      const String sentence =
          'Card 0004 has no chip linked yet. Tap it on a reader or type its UID.';
      final FakeCardStockRepository stock =
          FakeCardStockRepository(stock: <CardStockOverview>[stockRow(4)])
            ..writeError = const PostgrestException(
              message: sentence,
              code: '23001',
            );
      await _open(
        tester,
        stock: stock,
        scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
      );

      await _type(tester, '4');
      await _press(tester);

      expect(find.text(sentence), findsOneWidget);
    });

    testWidgets('the older path: the refusal sentence for another branch', (
      tester,
    ) async {
      final FakeMemberCardsRepository cards = FakeMemberCardsRepository()
        ..error = const PostgrestException(message: 'no', code: '42501');
      await _open(
        tester,
        memberCards: cards,
        scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
      );

      await _press(tester);

      expect(find.byKey(refusedFailureKey), findsOneWidget);
    });
  });
}
