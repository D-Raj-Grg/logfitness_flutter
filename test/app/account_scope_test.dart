// A different person signing in on the same phone must start from nothing.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/account_scope.dart';
import 'package:logfitness_flutter/app/theme_mode_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stands in for any provider that caches an account's records.
class _Cached extends Notifier<String> {
  @override
  String build() => 'nothing';

  void load(String value) => state = value;
}

final _cached = NotifierProvider<_Cached, String>(_Cached.new);

void main() {
  late StreamController<String?> users;

  setUp(() {
    // Choosing a theme writes it to disk; without this the write never ends.
    SharedPreferences.setMockInitialValues(<String, Object>{});
    users = StreamController<String?>.broadcast();
  });
  tearDown(() => users.close());

  Future<void> pump(WidgetTester tester, {String? initialUserId}) =>
      tester.pumpWidget(
        AccountScope(
          userIds: users.stream,
          initialUserId: initialUserId,
          themeMode: ThemeMode.light,
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) => Text(ref.watch(_cached)),
            ),
          ),
        ),
      );

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  Future<void> signedIn(WidgetTester tester, String? id) async {
    users.add(id);
    await tester.pumpAndSettle();
  }

  testWidgets('another account gets a new scope, the same one does not', (
    tester,
  ) async {
    await pump(tester, initialUserId: 'asha');
    container(tester).read(_cached.notifier).load("Asha's members");
    await container(
      tester,
    ).read(themeModeProvider.notifier).set(ThemeMode.dark);
    await tester.pump();

    // A token refresh, signing out, and Asha again.
    await signedIn(tester, 'asha');
    await signedIn(tester, null);
    await signedIn(tester, 'asha');
    expect(find.text("Asha's members"), findsOneWidget);

    await signedIn(tester, null);
    await signedIn(tester, 'bikash');
    expect(find.text('nothing'), findsOneWidget);
    // The phone's theme is not the account's.
    expect(container(tester).read(themeModeProvider), ThemeMode.dark);
  });

  testWidgets('the first sign-in keeps the scope it was typed into', (
    tester,
  ) async {
    await pump(tester);
    final before = container(tester);

    await signedIn(tester, 'asha');

    expect(container(tester), same(before));
  });
}
