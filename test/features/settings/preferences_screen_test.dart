// Settings -> Preferences, as far as the owner's freeze switch goes: it says
// what it does in the console's words, it is on for a gym that never saved the
// setting, and saving sends `freeze_enabled` through `set_org_setting`.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/orgs/org_settings_repository.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/domain/validation/org_preferences.dart';
import 'package:logfitness_flutter/features/members/member_detail_controller.dart';
import 'package:logfitness_flutter/features/settings/preferences/preferences_screen.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeOrgSettingsRepository implements OrgSettingsRepository {
  _FakeOrgSettingsRepository(this.stored);

  OrgPreferences stored;
  OrgPreferences? saved;
  Object? saveError;

  /// Runs after a successful save, so a test can move the "server" on.
  void Function(OrgPreferences)? onSaved;

  @override
  Future<OrgPreferences?> preferences(String orgId) async => stored;

  @override
  Future<void> savePreferences(OrgPreferences values) async {
    if (saveError != null) {
      throw saveError!;
    }
    saved = values;
    stored = values;
    onSaved?.call(values);
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// What the member profile reads the switch from.
class _FakeOrgsRepository implements OrgsRepository {
  bool enabled = true;

  @override
  Future<bool> getFreezeEnabled(String orgId) async => enabled;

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
  // The form is a lazy list and the freeze switch is its last section, below
  // the default 600px surface: a tall one builds the whole form, as scrolling
  // to the end of it does on a phone.
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        orgSettingsRepositoryProvider.overrideWithValue(repository),
        if (orgs != null) orgsRepositoryProvider.overrideWithValue(orgs),
        claimsProvider.overrideWithValue(claims),
      ],
      child: const MaterialApp(home: PreferencesScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

const Key _freezeSwitch = Key('preferences-freeze-enabled');

void main() {
  testWidgets('the freeze switch says what it does, in the console\'s words', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeOrgSettingsRepository(
        const OrgPreferences(
          cancellationWindowMinutes: 120,
          trackCheckOut: false,
          notificationLocale: 'en',
          freezeEnabled: true,
        ),
      ),
    );

    expect(find.text('Allow freezing memberships'), findsOneWidget);
    expect(
      find.text(
        'A freeze pauses a membership for 7 days and adds those days to its '
        'end date. Turn this off to remove the Freeze button. Freezes already '
        'running still end on their resume date.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a gym that never saved the setting has it on', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeOrgSettingsRepository(
        OrgPreferences.fromSettings(<String, dynamic>{}),
      ),
    );

    expect(
      tester.widget<SwitchListTile>(find.byKey(_freezeSwitch)).value,
      isTrue,
    );
  });

  testWidgets('switching it off and saving sends freeze_enabled = false', (
    WidgetTester tester,
  ) async {
    final _FakeOrgSettingsRepository repository = _FakeOrgSettingsRepository(
      OrgPreferences.fromSettings(<String, dynamic>{}),
    );
    await _pump(tester, repository);

    await tester.tap(find.byKey(_freezeSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save preferences'));
    await tester.pumpAndSettle();

    expect(repository.saved?.freezeEnabled, isFalse);
    expect(find.text('Preferences saved.'), findsOneWidget);
  });

  testWidgets('saving re-reads the switch the member profile cached', (
    WidgetTester tester,
  ) async {
    final _FakeOrgSettingsRepository repository = _FakeOrgSettingsRepository(
      OrgPreferences.fromSettings(<String, dynamic>{}),
    );
    final _FakeOrgsRepository orgs = _FakeOrgsRepository();
    repository.onSaved = (OrgPreferences v) => orgs.enabled = v.freezeEnabled;
    await _pump(tester, repository, orgs: orgs);
    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(PreferencesScreen)),
    );
    // The profile has already read it once and keeps the answer.
    expect(await container.read(freezeEnabledProvider.future), isTrue);

    await tester.tap(find.byKey(_freezeSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save preferences'));
    await tester.pumpAndSettle();

    expect(await container.read(freezeEnabledProvider.future), isFalse);
  });

  testWidgets('a gym that switched it off shows it off', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeOrgSettingsRepository(
        OrgPreferences.fromSettings(<String, dynamic>{'freeze_enabled': false}),
      ),
    );

    expect(
      tester.widget<SwitchListTile>(find.byKey(_freezeSwitch)).value,
      isFalse,
    );
  });

  testWidgets('a refused save is reported as a refusal, never as saved', (
    WidgetTester tester,
  ) async {
    final _FakeOrgSettingsRepository repository =
        _FakeOrgSettingsRepository(
            OrgPreferences.fromSettings(<String, dynamic>{}),
          )
          ..saveError = const PostgrestException(
            message: 'Only the owner can change gym preferences',
            code: '42501',
          );
    await _pump(tester, repository);

    await tester.tap(find.text('Save preferences'));
    await tester.pumpAndSettle();

    // A refusal is never swallowed into "saved".
    expect(find.text('Preferences saved.'), findsNothing);
    expect(find.textContaining('refused'), findsOneWidget);
  });
}
