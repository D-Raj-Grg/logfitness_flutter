// Telling printed card NO. 0004 which chip is inside it.
//
// The desk taps a freshly printed card on a reader and picks that tap; what
// must hold is that the chip they see chosen is the chip that is sent, and
// that "That chip is card 0007" -- the one sentence that stops two plastic
// cards sharing a chip -- reaches the screen as the database wrote it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/cards/card_stock.dart';
import 'package:logfitness_flutter/data/members/unassigned_card_scan.dart';
import 'package:logfitness_flutter/features/cards/link_chip_sheet.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'card_test_kit.dart';

ValueKey<String> _k(String key) => ValueKey<String>(key);

Future<SheetResult> _open(
  WidgetTester tester, {
  required FakeCardStockRepository stock,
  List<UnassignedCardScan> scans = const <UnassignedCardScan>[],
}) async {
  usePhone(tester);
  final SheetResult result = SheetResult();
  await tester.pumpWidget(
    cardsApp(
      stock: stock,
      scans: scans,
      child: sheetLauncher(
        (BuildContext context) => showLinkChipSheet(context, cardNo: 4),
        result,
      ),
    ),
  );
  await tester.tap(find.byKey(_k('open-sheet')));
  await tester.pumpAndSettle();
  return result;
}

Future<void> _press(WidgetTester tester) async {
  final Finder button = find.byKey(_k('link-chip-submit'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

FilledButton _button(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(_k('link-chip-submit')));

void main() {
  testWidgets('cannot be dismissed while linking, so a refusal is not lost', (
    tester,
  ) async {
    final FakeCardStockRepository stock = FakeCardStockRepository()
      ..gate = Completer<void>()
      ..writeError = const PostgrestException(
        message: 'That chip is card 0007',
        code: '23514',
      );
    final SheetResult result = await _open(
      tester,
      stock: stock,
      scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
    );
    final Finder button = find.byKey(_k('link-chip-submit'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    // The barrier, and a swipe down: neither closes it.
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(seconds: 1));
    await tester.fling(
      find.text('Link the chip in NO. 0004'),
      const Offset(0, 600),
      2000,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(result.closed, isFalse);

    stock.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('That chip is card 0007'), findsOneWidget);
  });

  testWidgets('a slow link still closes the sheet', (tester) async {
    final FakeCardStockRepository stock = FakeCardStockRepository()
      ..gate = Completer<void>();
    final SheetResult result = await _open(
      tester,
      stock: stock,
      scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
    );
    final Finder button = find.byKey(_k('link-chip-submit'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    stock.gate!.complete();
    await tester.pumpAndSettle();

    expect(result.message, 'Chip linked to NO. 0004.');
  });

  testWidgets('names the card and what to do with it', (tester) async {
    await _open(tester, stock: FakeCardStockRepository());

    expect(find.text('Link the chip in NO. 0004'), findsOneWidget);
    expect(find.textContaining('Tap NO. 0004 on a reader'), findsOneWidget);
  });

  testWidgets('with nothing tapped and nothing typed, it cannot be pressed', (
    tester,
  ) async {
    await _open(tester, stock: FakeCardStockRepository());

    expect(_button(tester).onPressed, isNull);
    expect(
      find.textContaining('No unknown cards tapped lately'),
      findsOneWidget,
    );
  });

  testWidgets('the newest tap is already chosen: one press', (tester) async {
    final FakeCardStockRepository stock = FakeCardStockRepository();
    final SheetResult result = await _open(
      tester,
      stock: stock,
      scans: <UnassignedCardScan>[
        scan('s1', '04A31B2C', taps: 3),
        scan('s2', '04FFEE11'),
      ],
    );

    expect(find.textContaining('3 taps'), findsOneWidget);
    await _press(tester);

    expect(stock.links, <Map<String, Object?>>[
      <String, Object?>{'cardNo': 4, 'cardUid': '04A31B2C'},
    ]);
    expect(result.closed, isTrue);
    expect(result.message, 'Chip linked to NO. 0004.');
  });

  testWidgets('a tap the desk picked beats the newest', (tester) async {
    final FakeCardStockRepository stock = FakeCardStockRepository();
    await _open(
      tester,
      stock: stock,
      scans: <UnassignedCardScan>[
        scan('s1', '04A31B2C'),
        scan('s2', '04FFEE11'),
      ],
    );

    await tester.tap(find.byKey(_k('card-uid-scan-s2')));
    await tester.pumpAndSettle();
    await _press(tester);

    expect(stock.links.single['cardUid'], '04FFEE11');
  });

  testWidgets('a typed UID is cleaned the way the readers write it', (
    tester,
  ) async {
    final FakeCardStockRepository stock = FakeCardStockRepository();
    await _open(tester, stock: stock);

    await tester.enterText(find.byKey(_k('card-uid-field')), '04:a3 1b:2c');
    await tester.pump();
    await _press(tester);

    expect(stock.links.single['cardUid'], '04A31B2C');
  });

  testWidgets('a UID that cannot be one is stopped here and explained', (
    tester,
  ) async {
    final FakeCardStockRepository stock = FakeCardStockRepository();
    await _open(tester, stock: stock);

    await tester.enterText(find.byKey(_k('card-uid-field')), 'ZZ');
    await tester.pump();
    await _press(tester);

    expect(stock.links, isEmpty);
    expect(find.text('A card UID is 8 to 20 hex characters'), findsOneWidget);
  });

  testWidgets('a tap from a chip that is already card 0009 says so', (
    tester,
  ) async {
    await _open(
      tester,
      stock: FakeCardStockRepository(
        stock: <CardStockOverview>[stockRow(9, cardUid: '04A31B2C')],
      ),
      scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
    );

    expect(find.text('Card 0009 · 04A31B2C'), findsOneWidget);
  });

  testWidgets(
    '"That chip is card 0007" is shown as written, and the sheet stays',
    (tester) async {
      const String sentence = 'That chip is card 0007';
      final FakeCardStockRepository stock = FakeCardStockRepository()
        ..writeError = const PostgrestException(
          message: sentence,
          code: '23001',
        );
      final SheetResult result = await _open(
        tester,
        stock: stock,
        scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
      );

      await _press(tester);

      expect(find.text(sentence), findsOneWidget);
      expect(find.byKey(failureViewKey), findsOneWidget);
      expect(result.closed, isFalse);
      expect(_button(tester).onPressed, isNotNull, reason: 'can be retried');
      // Nothing behind the sheet was re-read.
      expect(stock.stockQueries, isEmpty);
    },
  );

  testWidgets('a role that may not link chips gets the refusal sentence', (
    tester,
  ) async {
    final FakeCardStockRepository stock = FakeCardStockRepository()
      ..writeError = const PostgrestException(message: 'no', code: '42501');
    await _open(
      tester,
      stock: stock,
      scans: <UnassignedCardScan>[scan('s1', '04A31B2C')],
    );

    await _press(tester);

    expect(find.byKey(refusedFailureKey), findsOneWidget);
    expect(
      find.text(
        'The database refused that. It is outside the branches or the role you '
        'are assigned to.',
      ),
      findsOneWidget,
    );
  });
}
