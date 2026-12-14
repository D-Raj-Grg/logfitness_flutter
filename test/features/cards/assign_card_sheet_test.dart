// Handing printed card NO. 0004 to a member, starting from the card.
//
// What matters at the desk: the member is found the way the check-in box finds
// them, a card with no chip also needs a tap, a member who already holds a card
// must be told so before the press (not after a refusal), and when the database
// refuses -- in its own words -- that sentence is on the sheet, unaltered, and
// the sheet is still there to try again.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/members/member_card.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/features/common/search_view.dart';
import 'package:logfitness_flutter/features/cards/assign_card_sheet.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'card_test_kit.dart';

ValueKey<String> _k(String key) => ValueKey<String>(key);

FakeMembersSearch _members() => FakeMembersSearch(<MemberOverview>[
  memberOverview('7', 'Sita Rai'),
  memberOverview('8', 'Sita Karki', cardNo: 12),
]);

Future<SheetResult> _open(
  WidgetTester tester, {
  required FakeCardStockRepository stock,
  FakeMemberCardsRepository? memberCards,
  FakeMembersSearch? members,
  bool needsChip = false,
  List<UnassignedCardScan> scans = const <UnassignedCardScan>[],
}) async {
  usePhone(tester);
  final SheetResult result = SheetResult();
  await tester.pumpWidget(
    cardsApp(
      stock: stock,
      memberCards: memberCards,
      members: members ?? _members(),
      scans: scans,
      child: sheetLauncher(
        (BuildContext context) =>
            showAssignCardSheet(context, cardNo: 4, needsChip: needsChip),
        result,
      ),
    ),
  );
  await tester.tap(find.byKey(_k('open-sheet')));
  await tester.pumpAndSettle();
  return result;
}

/// Types into the member box and waits out the debounce and the search.
Future<void> _search(WidgetTester tester, String term) async {
  await tester.enterText(find.byKey(_k('assign-member-search')), term);
  // A frame, as between a key press and the debounce firing.
  await tester.pump();
  await tester.pump(kSearchDebounce);
  await tester.pumpAndSettle();
}

/// Taps a control the sheet may have scrolled out of view on a phone.
Future<void> _tapKey(WidgetTester tester, String key) async {
  final Finder target = find.byKey(_k(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

FilledButton _submit(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(_k('assign-submit')));

void main() {
  testWidgets(
    'says which card, and asks for nothing until a member is picked',
    (tester) async {
      await _open(tester, stock: FakeCardStockRepository());

      expect(find.text('Assign NO. 0004'), findsNWidgets(2));
      expect(_submit(tester).onPressed, isNull);
      // A card that already has its chip does not ask for a tap.
      expect(find.text('Recent unknown cards'), findsNothing);
    },
  );

  testWidgets('one letter is not a search', (tester) async {
    final FakeMembersSearch members = _members();
    await _open(tester, stock: FakeCardStockRepository(), members: members);

    await _search(tester, 'S');

    expect(members.terms, isEmpty);
  });

  testWidgets('finds a member, picks them, and assigns the number alone', (
    tester,
  ) async {
    final FakeCardStockRepository stock = FakeCardStockRepository();
    final SheetResult result = await _open(tester, stock: stock);

    await _search(tester, 'Sita Rai');
    await tester.tap(find.byKey(_k('assign-hit-7')));
    await tester.pumpAndSettle();
    expect(find.byKey(_k('assign-picked-member')), findsOneWidget);
    expect(_submit(tester).onPressed, isNotNull);

    await _tapKey(tester, 'assign-submit');

    expect(stock.assigns, <Map<String, Object?>>[
      <String, Object?>{
        'memberId': '7',
        'cardNo': 4,
        'cardUid': null,
        'replace': false,
      },
    ]);
    expect(result.closed, isTrue);
    expect(result.message, 'NO. 0004 assigned.');
  });

  testWidgets('no match says so', (tester) async {
    await _open(tester, stock: FakeCardStockRepository());

    await _search(tester, 'Zzz');

    expect(find.text('No members match.'), findsOneWidget);
  });

  group('a card with no chip yet', () {
    testWidgets('waits for a chip, and the newest tap is already chosen', (
      tester,
    ) async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      final SheetResult result = await _open(
        tester,
        stock: stock,
        needsChip: true,
        scans: <UnassignedCardScan>[
          scan('s1', '04A31B2C', taps: 2),
          scan('s2', '04FFEE11'),
        ],
      );
      expect(find.text('Recent unknown cards'), findsOneWidget);

      await _search(tester, 'Sita Rai');
      await tester.tap(find.byKey(_k('assign-hit-7')));
      await tester.pumpAndSettle();
      expect(_submit(tester).onPressed, isNotNull);

      await _tapKey(tester, 'assign-submit');

      expect(stock.assigns.single['cardUid'], '04A31B2C');
      expect(result.message, 'NO. 0004 assigned.');
    });

    testWidgets('a tap the desk chose beats the newest', (tester) async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      await _open(
        tester,
        stock: stock,
        needsChip: true,
        scans: <UnassignedCardScan>[
          scan('s1', '04A31B2C'),
          scan('s2', '04FFEE11'),
        ],
      );
      await _search(tester, 'Sita Rai');
      await tester.tap(find.byKey(_k('assign-hit-7')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(_k('card-uid-scan-s2')));
      await tester.pumpAndSettle();
      await _tapKey(tester, 'assign-submit');

      expect(stock.assigns.single['cardUid'], '04FFEE11');
    });

    testWidgets('with no tap to pick, the UID can be typed, colons and all', (
      tester,
    ) async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      await _open(tester, stock: stock, needsChip: true);
      await _search(tester, 'Sita Rai');
      await tester.tap(find.byKey(_k('assign-hit-7')));
      await tester.pumpAndSettle();
      expect(_submit(tester).onPressed, isNull, reason: 'no chip yet');

      await tester.enterText(find.byKey(_k('card-uid-field')), '04:a3:1b:2c');
      await tester.pump();
      expect(_submit(tester).onPressed, isNotNull);
      await _tapKey(tester, 'assign-submit');

      expect(stock.assigns.single['cardUid'], '04A31B2C');
    });

    testWidgets('a UID that cannot be one is stopped here, not sent', (
      tester,
    ) async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      await _open(tester, stock: stock, needsChip: true);
      await _search(tester, 'Sita Rai');
      await tester.tap(find.byKey(_k('assign-hit-7')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(_k('card-uid-field')), 'XYZ');
      await tester.pump();
      await _tapKey(tester, 'assign-submit');

      expect(stock.assigns, isEmpty);
      expect(find.text('A card UID is 8 to 20 hex characters'), findsOneWidget);
    });

    testWidgets('a tap from a chip that is already a card says which', (
      tester,
    ) async {
      await _open(
        tester,
        stock: FakeCardStockRepository(
          stock: <CardStockOverview>[stockRow(9, cardUid: '04A31B2C')],
        ),
        needsChip: true,
        scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
      );

      expect(find.text('Card 0009 · 04A31B2C'), findsOneWidget);
    });
  });

  group('a member who already holds a card', () {
    testWidgets('must be replaced on purpose, with the number on their row', (
      tester,
    ) async {
      final FakeCardStockRepository stock = FakeCardStockRepository();
      await _open(tester, stock: stock);
      await _search(tester, 'Sita Karki');
      expect(find.textContaining('holds NO. 0012'), findsOneWidget);

      await tester.tap(find.byKey(_k('assign-hit-8')));
      await tester.pumpAndSettle();
      expect(find.text('(they hold one now)'), findsOneWidget);
      expect(_submit(tester).onPressed, isNull);

      await _tapKey(tester, 'assign-replace');
      expect(_submit(tester).onPressed, isNotNull);
      await _tapKey(tester, 'assign-submit');

      expect(stock.assigns.single['replace'], isTrue);
    });

    testWidgets('an older chip with no number counts too', (tester) async {
      // The console reads "holds a card" off the printed number, so this member
      // would look empty-handed and the refusal would come after the press. The
      // sheet reads the live card instead.
      final FakeCardStockRepository stock = FakeCardStockRepository();
      await _open(
        tester,
        stock: stock,
        memberCards: FakeMemberCardsRepository(
          live: <String, MemberCard>{
            '7': MemberCard(
              id: 'card-old',
              orgId: 'org-1',
              memberId: '7',
              cardUid: 'BBBB0002',
              assignedAt: DateTime.utc(2026, 10, 1),
            ),
          },
        ),
      );
      await _search(tester, 'Sita Rai');
      await tester.tap(find.byKey(_k('assign-hit-7')));
      await tester.pumpAndSettle();

      expect(find.text('(they hold one now)'), findsOneWidget);
      expect(_submit(tester).onPressed, isNull);
    });

    testWidgets('picking somebody else un-ticks "replace"', (tester) async {
      await _open(tester, stock: FakeCardStockRepository());
      await _search(tester, 'Sita Karki');
      await tester.tap(find.byKey(_k('assign-hit-8')));
      await tester.pumpAndSettle();
      await _tapKey(tester, 'assign-replace');

      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      await _search(tester, 'Sita Rai');
      await tester.tap(find.byKey(_k('assign-hit-7')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<CheckboxListTile>(find.byKey(_k('assign-replace'))).value,
        isFalse,
      );
    });
  });

  group('when the database says no', () {
    Future<FakeCardStockRepository> refused(
      WidgetTester tester,
      PostgrestException error, {
      bool needsChip = false,
    }) async {
      final FakeCardStockRepository stock = FakeCardStockRepository()
        ..writeError = error;
      await _open(
        tester,
        stock: stock,
        needsChip: needsChip,
        scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
      );
      await _search(tester, 'Sita Rai');
      await tester.tap(find.byKey(_k('assign-hit-7')));
      await tester.pumpAndSettle();
      await _tapKey(tester, 'assign-submit');
      return stock;
    }

    testWidgets('"in someone\'s hand" is shown as written, and stays', (
      tester,
    ) async {
      const String sentence =
          'Card 0004 is in someone\'s hand; revoke it first';
      final FakeCardStockRepository stock = await refused(
        tester,
        const PostgrestException(message: sentence, code: '23001'),
      );

      expect(find.text(sentence), findsOneWidget);
      expect(find.byKey(failureViewKey), findsOneWidget);
      // The sheet is still open and the press can be made again.
      expect(find.byKey(_k('assign-submit')), findsOneWidget);
      expect(_submit(tester).onPressed, isNotNull);
      // Nothing behind it was re-read: the refusal changed nothing.
      expect(stock.stockQueries, isEmpty);
    });

    testWidgets('"no chip linked yet" is shown as written', (tester) async {
      const String sentence =
          'Card 0004 has no chip linked yet. Tap it on a reader or type its UID.';
      await refused(
        tester,
        const PostgrestException(message: sentence, code: '23001'),
      );

      expect(find.text(sentence), findsOneWidget);
    });

    testWidgets('another branch\'s member is the refusal sentence', (
      tester,
    ) async {
      await refused(
        tester,
        const PostgrestException(message: 'denied', code: '42501'),
      );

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
}
