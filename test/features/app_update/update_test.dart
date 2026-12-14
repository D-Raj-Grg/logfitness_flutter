import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/features/app_update/app_version_tile.dart';
import 'package:logfitness_flutter/features/app_update/update_controller.dart';
import 'package:logfitness_flutter/features/app_update/update_prompt.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the faked phone and App Store were asked to do.
class _Phone {
  String? store = '2.1';
  DateTime now = DateTime(2026, 12, 11, 9);
  int lookups = 0;
  int opened = 0;
}

Future<void> _pump(
  WidgetTester tester,
  _Phone phone, {
  bool enabled = true,
  Widget child = const SizedBox.shrink(),
  bool prompter = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      // A fresh scope each time, as a new launch would be.
      key: UniqueKey(),
      overrides: [
        updateCheckEnabledProvider.overrideWithValue(enabled),
        appVersionProvider.overrideWith((ref) => '2.0.0'),
        updateClockProvider.overrideWithValue(() => phone.now),
        storeVersionReaderProvider.overrideWithValue(() async {
          phone.lookups++;
          return phone.store;
        }),
        openAppStoreProvider.overrideWithValue(() async {
          phone.opened++;
          return true;
        }),
      ],
      child: MaterialApp(
        home: prompter
            ? UpdatePrompter(child: Scaffold(body: child))
            : Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _resume(WidgetTester tester) async {
  for (final AppLifecycleState state in <AppLifecycleState>[
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

final Finder _title = find.text('Update available');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('once a day for each version', () async {
    final DateTime morning = DateTime(2026, 12, 11, 8);
    expect(await claimUpdatePrompt('2.1', morning), isTrue);
    expect(await claimUpdatePrompt('2.1', DateTime(2026, 12, 11, 23)), isFalse);
    expect(await claimUpdatePrompt('2.2', morning), isTrue);
    expect(await claimUpdatePrompt('2.2', DateTime(2026, 12, 12)), isTrue);
  });

  test('is off under flutter test', () {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(updateCheckEnabledProvider), isFalse);
  });

  group('dialog', () {
    testWidgets('Update opens the App Store', (tester) async {
      final _Phone phone = _Phone();
      await _pump(tester, phone);
      expect(_title, findsOneWidget);

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();
      expect(phone.opened, 1);
      expect(_title, findsNothing);
    });

    testWidgets('Later closes it for the rest of the day', (tester) async {
      final _Phone phone = _Phone();
      await _pump(tester, phone);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(phone.opened, 0);

      await _pump(tester, phone);
      expect(_title, findsNothing);

      phone.now = DateTime(2026, 12, 12, 9);
      await _resume(tester);
      expect(_title, findsOneWidget);
    });

    testWidgets('not shown when up to date or nothing is learned', (
      tester,
    ) async {
      for (final String? store in <String?>['2.0', '1.6', null]) {
        await _pump(tester, _Phone()..store = store);
        expect(_title, findsNothing, reason: '$store');
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('does nothing where checking is off', (tester) async {
      final _Phone phone = _Phone();
      await _pump(tester, phone, enabled: false);
      expect(_title, findsNothing);
      expect(phone.lookups, 0);
    });

    testWidgets('waits while a form has the keyboard', (tester) async {
      final _Phone phone = _Phone();
      await _pump(tester, phone, child: const TextField(autofocus: true));
      expect(_title, findsNothing);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await _resume(tester);
      expect(_title, findsOneWidget);
    });

    testWidgets('waits while another screen is on top', (tester) async {
      final _Phone phone = _Phone()..store = '2.0';
      await _pump(tester, phone);

      final NavigatorState navigator = tester.state(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Collect payment')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      phone
        ..store = '2.1'
        ..now = DateTime(2026, 12, 11, 11);
      await _resume(tester);
      expect(phone.lookups, 2);
      expect(_title, findsNothing);

      navigator.pop();
      await tester.pumpAndSettle();
      await _resume(tester);
      expect(_title, findsOneWidget);
    });
  });

  group('settings row', () {
    Future<void> pumpRow(
      WidgetTester tester,
      _Phone phone, {
      bool enabled = true,
    }) => _pump(
      tester,
      phone,
      enabled: enabled,
      prompter: false,
      child: const AppVersionTile(),
    );

    testWidgets('a tap checks, and the next opens the store', (tester) async {
      final _Phone phone = _Phone();
      await pumpRow(tester, phone);
      expect(find.text('Version 2.0.0'), findsOneWidget);
      expect(find.text('Tap to check for updates'), findsOneWidget);

      await tester.tap(find.byKey(appVersionTileKey));
      await tester.pumpAndSettle();
      expect(_title, findsOneWidget);

      await tester.tap(find.byKey(appVersionTileKey));
      await tester.pumpAndSettle();
      expect(phone.opened, 1);
    });

    testWidgets('says up to date, or that it could not check', (tester) async {
      final _Phone phone = _Phone()..store = null;
      await pumpRow(tester, phone);
      await tester.tap(find.byKey(appVersionTileKey));
      await tester.pumpAndSettle();
      expect(find.text('Could not check. Tap to retry'), findsOneWidget);

      phone.store = '2.0';
      await tester.tap(find.byKey(appVersionTileKey));
      await tester.pumpAndSettle();
      expect(find.text('Up to date'), findsOneWidget);
    });

    testWidgets('the automatic updates line is behind info', (tester) async {
      await pumpRow(tester, _Phone());
      expect(find.text(kAutoUpdateHelp), findsNothing);
      await tester.tap(find.byKey(appUpdateInfoKey));
      await tester.pumpAndSettle();
      expect(find.text(kAutoUpdateHelp), findsOneWidget);
    });

    testWidgets('only the version where checking is off', (tester) async {
      await pumpRow(tester, _Phone(), enabled: false);
      expect(find.text('Version 2.0.0'), findsOneWidget);
      expect(find.byKey(appUpdateInfoKey), findsNothing);
      expect(find.text('Tap to check for updates'), findsNothing);
    });
  });
}
