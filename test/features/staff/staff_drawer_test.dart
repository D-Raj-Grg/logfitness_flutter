// The side menu on its own: the badge hook later screens will use, and how it
// behaves on a screen too short for its list. The real shell around it, and the
// role-by-role contents, are in `staff_shell_test.dart`.
//
// The drawer is handed a destination list, so these tests can give it entries
// with a badge on them without a role that happens to produce one, and put it
// in a Scaffold with an empty body -- which is what makes the short-screen
// cases about the menu and nothing else.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every `overrides`
// list below stays an untyped literal.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/auth/auth_repository.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_destinations.dart';
import 'package:logfitness_flutter/features/staff/staff_drawer.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// What a badge hook reads, standing in for a real provider such as "pending
/// requests".
class _Pending extends Notifier<int?> {
  @override
  int? build() => 3;

  void set(int? value) => state = value;
}

final _pending = NotifierProvider<_Pending, int?>(_Pending.new);

/// A hook the way the real ones will be written: a top-level function that
/// watches a provider.
int? _pendingBadge(WidgetRef ref) => ref.watch(_pending);

Widget _blank() => const SizedBox.shrink();

const StaffDestination _members = StaffDestination(
  id: 'members',
  label: 'Members',
  icon: Icons.people_outline,
  selectedIcon: Icons.people,
  builder: _blank,
);

const StaffDestination _requests = StaffDestination(
  id: 'requests',
  label: 'Requests',
  icon: Icons.inbox_outlined,
  selectedIcon: Icons.inbox,
  builder: _blank,
  group: StaffDestinationGroup.insight,
  badge: _pendingBadge,
);

const StaffDestination _settings = StaffDestination(
  id: 'settings',
  label: 'Settings',
  icon: Icons.settings_outlined,
  selectedIcon: Icons.settings,
  builder: _blank,
  group: StaffDestinationGroup.account,
);

/// Only what the header reads: no staff row, so it falls back to the app name.
class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository([this.staff]);

  /// A read the test finishes when it chooses; `null` answers "no row" at once.
  final Future<CurrentStaff?>? staff;

  @override
  Future<CurrentStaff?> currentStaff() => staff ?? Future.value();

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// A harness around [StaffDrawer]. [selections] collects what was chosen,
/// [signOuts] counts the sign-out taps.
class _Harness {
  final List<StaffDestination> selections = <StaffDestination>[];
  int signOuts = 0;
  late final ProviderContainer container;

  Future<void> pump(
    WidgetTester tester, {
    required List<StaffDestination> destinations,
    StaffDestination? selected,
    Size size = const Size(400, 800),
    double textScale = 1,
    Future<CurrentStaff?>? staff,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // The header reads the role and the display row, and the branch
          // switcher reads the claims; none of them has a Supabase client.
          principalProvider.overrideWithValue(
            const AsyncValue<Principal>.data(Principal.notLinked()),
          ),
          claimsProvider.overrideWithValue(null),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(staff)),
        ],
        child: MaterialApp(
          theme: appLightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return Scaffold(
                drawer: StaffDrawer(
                  destinations: destinations,
                  selected: selected,
                  onSelected: selections.add,
                  onSignOut: () async => signOuts++,
                ),
                body: const SizedBox.expand(),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> open(WidgetTester tester) async {
    Scaffold.of(tester.element(find.byType(SizedBox).first)).openDrawer();
    await tester.pumpAndSettle();
  }

  bool isOpen(WidgetTester tester) =>
      Scaffold.of(tester.element(find.byType(SizedBox).first)).isDrawerOpen;
}

Finder _inItem(String id, Finder matching) =>
    find.descendant(of: find.byKey(staffDrawerItemKey(id)), matching: matching);

void main() {
  group('badge hook', () {
    testWidgets('renders the count when the hook returns more than zero', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[_members, _requests],
      );
      await harness.open(tester);

      expect(_inItem('requests', find.byType(Badge)), findsOneWidget);
      expect(_inItem('requests', find.text('3')), findsOneWidget);
    });

    testWidgets('a destination without a hook has no badge', (tester) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[_members, _requests],
      );
      await harness.open(tester);

      expect(_inItem('members', find.byType(Badge)), findsNothing);
    });

    testWidgets('shows nothing -- not a zero -- for null or zero', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[_members, _requests],
      );
      await harness.open(tester);

      harness.container.read(_pending.notifier).set(0);
      await tester.pumpAndSettle();
      expect(_inItem('requests', find.byType(Badge)), findsNothing);
      expect(_inItem('requests', find.text('0')), findsNothing);

      harness.container.read(_pending.notifier).set(null);
      await tester.pumpAndSettle();
      expect(_inItem('requests', find.byType(Badge)), findsNothing);
    });

    testWidgets('follows the provider the hook watches', (tester) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[_members, _requests],
      );
      await harness.open(tester);
      expect(_inItem('requests', find.text('3')), findsOneWidget);

      harness.container.read(_pending.notifier).set(7);
      await tester.pumpAndSettle();

      expect(_inItem('requests', find.text('7')), findsOneWidget);
      expect(_inItem('requests', find.text('3')), findsNothing);
    });

    testWidgets('is on the selected icon too, so it survives selection', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[_members, _requests],
        selected: _requests,
      );
      await harness.open(tester);

      expect(_inItem('requests', find.text('3')), findsOneWidget);
    });

    testWidgets('the same helper badges a bottom-bar icon', (tester) async {
      // The bar uses `staffDestinationIcon` too; this is its contract.
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                return Column(
                  children: <Widget>[
                    staffDestinationIcon(ref, _requests, _requests.icon),
                    staffDestinationIcon(ref, _members, _members.icon),
                  ],
                );
              },
            ),
          ),
        ),
      );

      expect(find.byType(Badge), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });
  });

  group('selection', () {
    testWidgets('the selected background stays on its row when the names '
        'arrive late', (tester) async {
      final staff = Completer<CurrentStaff?>();
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[_members, _requests],
        selected: _members,
        staff: staff.future,
      );
      await harness.open(tester);

      final row = find.byKey(staffDrawerItemKey('members'));
      final selectedColor = appLightTheme.colorScheme.secondaryContainer;
      final background = find.byWidgetPredicate(
        (widget) => widget is Material && widget.color == selectedColor,
      );
      final before = tester.getRect(row);

      staff.complete(
        const CurrentStaff(
          staffId: 'staff-1',
          orgId: 'org-1',
          orgName: 'Iron Temple Gym',
          fullName: 'Sita Rai',
          email: 'sita@example.com',
          role: StaffRole.owner,
          branchIds: <String>['branch-1'],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Iron Temple Gym'), findsOneWidget);
      expect(tester.getRect(row), before, reason: 'the header must not grow');
      expect(background, findsOneWidget);
      expect(find.descendant(of: row, matching: background), findsOneWidget);
    });

    testWidgets('tapping an item closes the menu and reports the choice', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[_members, _requests],
        selected: _members,
      );
      await harness.open(tester);
      expect(harness.isOpen(tester), isTrue);

      await tester.tap(find.byKey(staffDrawerItemKey('requests')));
      await tester.pumpAndSettle();

      expect(harness.isOpen(tester), isFalse);
      expect(harness.selections, <StaffDestination>[_requests]);
    });

    testWidgets('a second tap while the menu is closing does not pop the page '
        'underneath', (tester) async {
      // `Navigator.pop` here would, on the second tap, pop the route the
      // Scaffold lives in rather than the drawer.
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[_members, _requests],
      );
      await harness.open(tester);

      await tester.tap(find.byKey(staffDrawerItemKey('requests')));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(find.byKey(staffDrawerItemKey('members')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('lists nothing but the way out when given no destinations', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(tester, destinations: const <StaffDestination>[]);
      await harness.open(tester);

      expect(
        find.byWidgetPredicate((widget) {
          final key = widget.key;
          return key is ValueKey<String> && key.value.startsWith('drawer-');
        }),
        findsNothing,
      );
      expect(find.text('Front desk'), findsNothing);
      expect(find.byKey(staffDrawerSignOutKey), findsOneWidget);
    });

    testWidgets('Sign out closes the menu, then signs out', (tester) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[_members],
      );
      await harness.open(tester);

      await tester.tap(find.byKey(staffDrawerSignOutKey));
      await tester.pumpAndSettle();

      expect(harness.signOuts, 1);
      expect(harness.isOpen(tester), isFalse);
    });
  });

  group('on a screen too short for the list', () {
    // 320 tall: a small phone on its side. Twelve destinations plus the
    // header is several times that.
    final many = <StaffDestination>[
      for (var i = 0; i < 12; i++)
        StaffDestination(
          id: 'screen-$i',
          label: 'Screen $i',
          icon: Icons.circle_outlined,
          selectedIcon: Icons.circle,
          builder: _blank,
        ),
      _settings,
    ];

    testWidgets('lays out without overflow, with Sign out still on screen', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: many,
        size: const Size(568, 320),
      );
      await harness.open(tester);

      expect(tester.takeException(), isNull);
      final signOut = find.byKey(staffDrawerSignOutKey);
      expect(signOut, findsOneWidget);
      // Pinned under the scrolling list, not pushed off the bottom of it.
      expect(tester.getRect(signOut).bottom, lessThanOrEqualTo(320));

      await tester.tap(signOut);
      await tester.pumpAndSettle();
      expect(harness.signOuts, 1);
    });

    testWidgets('the last item is reachable by scrolling the list', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: many,
        size: const Size(568, 320),
      );
      await harness.open(tester);

      await tester.dragUntilVisible(
        find.byKey(staffDrawerItemKey('settings')),
        find.descendant(
          of: find.byKey(staffDrawerKey),
          matching: find.byType(ListView),
        ),
        const Offset(0, -100),
      );
      // `dragUntilVisible` ends on an `ensureVisible` it does not lay out.
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(staffDrawerItemKey('settings')));
      await tester.pumpAndSettle();

      expect(harness.selections, <StaffDestination>[_settings]);
    });

    testWidgets('and at 320 px wide with long labels and large text', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(
        tester,
        destinations: const <StaffDestination>[
          _members,
          StaffDestination(
            id: 'long',
            label: 'Membership renewals awaiting approval',
            icon: Icons.circle_outlined,
            selectedIcon: Icons.circle,
            builder: _blank,
          ),
          _requests,
          _settings,
        ],
        size: const Size(320, 568),
        textScale: 1.6,
      );
      await harness.open(tester);

      expect(tester.takeException(), isNull);
      // Cut short with an ellipsis rather than pushed past the drawer's edge.
      expect(
        tester
            .getRect(find.text('Membership renewals awaiting approval'))
            .right,
        lessThanOrEqualTo(320),
      );
    });
  });
}
