// Settings -> Preferences, as far as the owner's check-out switch goes: it says
// what it does in the console's words, it is OFF for a gym that never saved the
// setting, saving sends `track_check_out` through `set_org_setting`, and the
// screens that cached the answer read it again.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/orgs/org_settings_repository.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/org_preferences.dart';
import 'package:logfitness_flutter/features/settings/preferences/preferences_screen.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

class _FakeOrgSettingsRepository implements OrgSettingsRepository {
  _FakeOrgSettingsRepository(this.stored);

  OrgPreferences stored;
  OrgPreferences? saved;

  /// Runs after a successful save, so a test can move the "server" on.
  void Function(OrgPreferences)? onSaved;

  @override
  Future<OrgPreferences?> preferences(String orgId) async => stored;

  @override
  Future<void> savePreferences(OrgPreferences values) async {
    saved = values;
    stored = values;
    onSaved?.call(values);
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// What the attendance surfaces read the switch from.
class _FakeOrgsRepository implements OrgsRepository {
  bool enabled = false;

  @override
  Future<bool> getTrackCheckOut(String orgId) async => enabled;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester,
  _FakeOrgSettingsRepository repository, {
  OrgsRepository? orgs,
}) async {
  const AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: StaffRole.owner,
    branchIds: <String>[],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        orgSettingsRepositoryProvider.overrideWithValue(repository),
        orgsRepositoryProvider.overrideWithValue(orgs ?? _FakeOrgsRepository()),
        claimsProvider.overrideWithValue(claims),
      ],
      child: const MaterialApp(home: PreferencesScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

const Key _checkOutSwitch = Key('preferences-track-check-out');

void main() {
  testWidgets(
    'the check-out switch says what it does, in the console\'s words',
    (WidgetTester tester) async {
      await _pump(
        tester,
        _FakeOrgSettingsRepository(
          OrgPreferences.fromSettings(<String, dynamic>{}),
        ),
      );

      expect(
        find.text('Record when members leave (check-out)'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Turn this on only if your gym has a way to check people out, such as '
          'an exit reader. While it is off, the Check out button, the '
          '“In the gym now” list, and the Out and Duration columns are '
          'hidden, because without check-outs everyone who came in would look '
          'like they never left. Visits are still recorded either way.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('a gym that never saved the setting has it off', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeOrgSettingsRepository(
        OrgPreferences.fromSettings(<String, dynamic>{}),
      ),
    );

    expect(
      tester.widget<SwitchListTile>(find.byKey(_checkOutSwitch)).value,
      isFalse,
    );
  });

  testWidgets('a gym that turned it on shows it on', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeOrgSettingsRepository(
        OrgPreferences.fromSettings(<String, dynamic>{'track_check_out': true}),
      ),
    );

    expect(
      tester.widget<SwitchListTile>(find.byKey(_checkOutSwitch)).value,
      isTrue,
    );
  });

  testWidgets('switching it on and saving sends track_check_out = true', (
    WidgetTester tester,
  ) async {
    final _FakeOrgSettingsRepository repository = _FakeOrgSettingsRepository(
      OrgPreferences.fromSettings(<String, dynamic>{}),
    );
    await _pump(tester, repository);

    await tester.ensureVisible(find.byKey(_checkOutSwitch));
    await tester.tap(find.byKey(_checkOutSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save preferences'));
    await tester.pumpAndSettle();

    expect(repository.saved?.trackCheckOut, isTrue);
    expect(find.text('Preferences saved.'), findsOneWidget);
  });

  testWidgets('saving without touching it leaves it off', (
    WidgetTester tester,
  ) async {
    final _FakeOrgSettingsRepository repository = _FakeOrgSettingsRepository(
      OrgPreferences.fromSettings(<String, dynamic>{}),
    );
    await _pump(tester, repository);

    await tester.tap(find.text('Save preferences'));
    await tester.pumpAndSettle();

    expect(repository.saved?.trackCheckOut, isFalse);
  });

  testWidgets('saving re-reads the answer the attendance surfaces cached', (
    WidgetTester tester,
  ) async {
    final _FakeOrgSettingsRepository repository = _FakeOrgSettingsRepository(
      OrgPreferences.fromSettings(<String, dynamic>{}),
    );
    final _FakeOrgsRepository orgs = _FakeOrgsRepository();
    repository.onSaved = (OrgPreferences v) => orgs.enabled = v.trackCheckOut;
    await _pump(tester, repository, orgs: orgs);
    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(PreferencesScreen)),
    );
    // A member profile has already read it once and keeps the answer. The
    // listener is what keeps the auto-dispose provider cached, as the mounted
    // screens do; without it the provider is gone by the time the save
    // finishes and the last read builds a fresh one, whatever the save did.
    container.listen<AsyncValue<bool>>(trackCheckOutProvider, (_, _) {});
    expect(await container.read(trackCheckOutProvider.future), isFalse);

    await tester.ensureVisible(find.byKey(_checkOutSwitch));
    await tester.tap(find.byKey(_checkOutSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save preferences'));
    await tester.pumpAndSettle();

    expect(await container.read(trackCheckOutProvider.future), isTrue);
  });
}
