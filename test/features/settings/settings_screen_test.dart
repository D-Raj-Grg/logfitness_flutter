import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/legal_links.dart';
import 'package:logfitness_flutter/app/theme_mode_controller.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/settings/schedule/schedule_screen.dart';
import 'package:logfitness_flutter/features/settings/settings_screen.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _pump(WidgetTester tester, ThemeMode start) async {
  final container = ProviderContainer(
    overrides: [themeModeStartupProvider.overrideWithValue(start)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('offers all three modes', (WidgetTester tester) async {
    await _pump(tester, ThemeMode.light);
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
  });

  testWidgets('choosing dark applies it', (WidgetTester tester) async {
    final container = await _pump(tester, ThemeMode.light);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  testWidgets('says what the choice actually means', (
    WidgetTester tester,
  ) async {
    await _pump(tester, ThemeMode.system);
    // "System" is the one that needs explaining, because it is the only mode
    // whose result depends on something outside the app.
    expect(find.textContaining("Follows this phone's setting"), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(find.textContaining('whatever the phone is set to'), findsOneWidget);
  });

  test('every mode has a label and an icon', () {
    for (final ThemeMode m in ThemeMode.values) {
      expect(themeModeLabel(m), isNotEmpty);
      expect(themeModeIcon(m), isNotNull);
    }
  });

  group('gym schedule row', () {
    // `Override` is not exported by flutter_riverpod 3.1.0, so the overrides
    // list stays an untyped literal.
    Future<void> pumpAs(WidgetTester tester, StaffRole role) async {
      final container = ProviderContainer(
        overrides: [
          themeModeStartupProvider.overrideWithValue(ThemeMode.light),
          // Only the capability under test: the owner's own rows would read
          // gateways and plans, which is not what is being asserted here.
          staffCapabilitiesProvider.overrideWithValue(
            capabilitiesFor(role).intersection(<StaffCapability>{
              StaffCapability.manageGymSchedule,
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
        ),
      );
      await tester.pumpAndSettle();
    }

    const row = ValueKey<String>('settings-schedule');

    testWidgets('an owner and a manager are offered it', (tester) async {
      for (final role in <StaffRole>[StaffRole.owner, StaffRole.manager]) {
        await pumpAs(tester, role);
        expect(find.byKey(row), findsOneWidget, reason: role.wire);
        expect(find.text('Gym schedule'), findsOneWidget);
      }
    });

    testWidgets('a front desk and a trainer are not', (tester) async {
      for (final role in <StaffRole>[StaffRole.frontDesk, StaffRole.trainer]) {
        await pumpAs(tester, role);
        expect(find.byKey(row), findsNothing, reason: role.wire);
      }
    });

    testWidgets('opens the schedule screen', (tester) async {
      await pumpAs(tester, StaffRole.manager);

      await tester.tap(find.byKey(row));
      await tester.pumpAndSettle();

      expect(find.byType(ScheduleScreen), findsOneWidget);
    });
  });

  group('devices row', () {
    Future<void> pumpWith(
      WidgetTester tester,
      Set<StaffCapability> caps,
    ) async {
      final container = ProviderContainer(
        overrides: [
          themeModeStartupProvider.overrideWithValue(ThemeMode.light),
          staffCapabilitiesProvider.overrideWithValue(caps),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
        ),
      );
      await tester.pumpAndSettle();
    }

    const row = ValueKey<String>('settings-devices');

    testWidgets('offered with manageDevices, on one short line', (
      tester,
    ) async {
      await pumpWith(tester, <StaffCapability>{StaffCapability.manageDevices});
      expect(find.byKey(row), findsOneWidget);
      final Text subtitle = tester.widget<Text>(
        find.text('RFID door readers and the SIM modem'),
      );
      expect(subtitle.maxLines, 1);
    });

    testWidgets('not offered without it', (tester) async {
      await pumpWith(tester, const <StaffCapability>{});
      expect(find.byKey(row), findsNothing);
    });
  });

  group('legal and support', () {
    // The store listing is not the only place these have to exist: App Review
    // opens the app and looks for them, and a person who wants their account
    // gone is holding a phone, not App Store Connect.
    testWidgets('every hosted page the stores ask for is reachable in app', (
      WidgetTester tester,
    ) async {
      await _pump(tester, ThemeMode.light);

      for (final key in const <String>[
        'settings-privacy',
        'settings-terms',
        'settings-support',
        'settings-delete-account',
      ]) {
        expect(
          find.byKey(ValueKey<String>(key)),
          findsOneWidget,
          reason: '$key is required by App Store review or Play Data safety',
        );
      }
    });

    test('the URLs are the ones published, and are https', () {
      // Pinned so a typo cannot ship: these exact strings go into App Store
      // Connect and the Play Data safety form, and a 404 there is a rejection.
      expect(
        privacyPolicyUrl,
        'https://d-raj-grg.github.io/legal/gymtross/privacy.html',
      );
      expect(termsUrl, 'https://d-raj-grg.github.io/legal/gymtross/terms.html');
      expect(
        supportUrl,
        'https://d-raj-grg.github.io/legal/gymtross/support.html',
      );
      expect(
        deleteAccountUrl,
        'https://d-raj-grg.github.io/legal/gymtross/delete-account.html',
      );
    });
  });
}
