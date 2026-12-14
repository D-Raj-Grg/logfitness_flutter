// Each of the four staff roles sees exactly the destinations PLANNING.md §4
// grants it, and none it does not -- in the side menu, which lists all of
// them, and in the bottom bar, which is the first four.
//
// The negative half is the point: a nav filter that is too generous is
// invisible in a screenshot and only shows up as a refusal at the counter.
//
// The menu's own behaviour (opens from the menu button, closes itself on a
// tap and then shows the screen, highlights where you are, fits 320 px) is
// here too, against the real shell; the badge hook and the drawer in
// isolation are in `staff_drawer_test.dart`.
//
// `principalProvider` is overridden with a fixed `AsyncValue` per role, the
// same way `test/app/router_test.dart` does it, so the real
// staffRole -> capabilities -> destinations chain is exercised. Only
// `authRepositoryProvider` is faked, because the app bar reads the staff
// display name through it and there is no Supabase client in a widget test.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every `overrides`
// list below stays an untyped literal.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/features/attendance/check_in_destination.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/auth/auth_repository.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/dashboard/dashboard_models.dart';
import 'package:logfitness_flutter/data/dashboard/dashboard_repository.dart';
import 'package:logfitness_flutter/data/members/member_list_query.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/branch_switcher.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_destinations.dart';
import 'package:logfitness_flutter/features/staff/staff_drawer.dart';
import 'package:logfitness_flutter/features/staff/staff_shell.dart';
import 'package:logfitness_flutter/features/visitors/visitor_log_screen.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Snapshot;

import '../phone/phone_fakes.dart';
import 'badge_test_fakes.dart';

/// Every member throws except the two the shell actually calls, so an
/// unexpected network read surfaces immediately instead of hanging.
class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.staff});

  /// What `current_staff()` answers; `null` is "not resolved", which the
  /// chrome must tolerate.
  final CurrentStaff? staff;

  int signOutCalls = 0;

  @override
  Future<CurrentStaff?> currentStaff() async => staff;

  @override
  Future<void> signOut() async => signOutCalls++;

  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<Session?> refreshSession() => throw UnimplementedError();

  @override
  Future<String> linkStaffAccount() => throw UnimplementedError();

  @override
  Future<void> sendPasswordReset(String email) => throw UnimplementedError();

  @override
  Future<UserResponse> updatePassword(String password) =>
      throw UnimplementedError();
}

/// An empty dashboard: the shell lands on it.
class _FakeDashboardRepository implements DashboardRepository {
  @override
  Future<Snapshot> snapshot(List<String>? branchIds) async =>
      const Snapshot(<SnapshotRow>[]);

  @override
  Future<DashboardToday?> today(List<String>? branchIds) async => null;

  @override
  Future<ReportsOverview?> overview(List<String>? branchIds) async => null;

  @override
  Future<List<ActivityEntry>> latestActivity(List<String>? branchIds) async =>
      const <ActivityEntry>[];
}

/// An empty member list. Members is the screen the shell lands on, so without
/// this it renders its error state (there is no Supabase client here), and
/// that state is not what the small-phone tests are about.
class _FakeMembersRepository implements MembersRepository {
  @override
  Future<MemberListResult> listMembers(
    MemberListQuery query, {
    List<String>? branchIds,
    MemberSort sort = MemberSort.name,
  }) async => MemberListResult(
    rows: const [],
    total: 0,
    page: query.page,
    pageSize: query.pageSize,
  );

  @override
  Future<MemberStatusCounts> memberStatusCounts({
    List<String>? branchIds,
  }) async => const MemberStatusCounts(
    active: 0,
    expiring: 0,
    expired: 0,
    frozen: 0,
    withDues: 0,
  );

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Branch _branch(String id, String name) => Branch(
  id: id,
  orgId: 'org-1',
  name: name,
  status: BranchStatus.active,
  createdAt: DateTime.utc(2026, 1, 1),
  updatedAt: DateTime.utc(2026, 1, 1),
);

/// What a badge hook reads: a count the test can change while the shell is up.
class _Count extends Notifier<int?> {
  @override
  int? build() => 4;

  void set(int? value) => state = value;
}

final _count = NotifierProvider<_Count, int?>(_Count.new);

int? _countBadge(WidgetRef ref) => ref.watch(_count);

/// A destination for the badge tests. No `requires`, so every role is offered
/// it, over an empty screen.
StaffDestination _destination(
  String id, {
  int? Function(WidgetRef ref)? badge,
  StaffDestinationGroup group = StaffDestinationGroup.daily,
}) => StaffDestination(
  id: id,
  label: id,
  icon: Icons.circle_outlined,
  selectedIcon: Icons.circle,
  builder: _blank,
  group: group,
  badge: badge,
);

Widget _blank() => const SizedBox.shrink();

/// Six destinations, so the bar is the first four and `requests` and
/// `settings` are menu-only. [badged] names the ones that carry [_countBadge].
// `Override` is not exported by flutter_riverpod 3.1.0, hence `dynamic`.
dynamic _destinationsWith(Set<String> badged) =>
    staffDestinationsProvider.overrideWithValue(<StaffDestination>[
      for (final id in <String>[
        'members',
        'visitors',
        'collection',
        'reports',
        'requests',
        'settings',
      ])
        _destination(id, badge: badged.contains(id) ? _countBadge : null),
    ]);

AppClaims _claimsFor(
  StaffRole role, {
  List<String> branchIds = const <String>['branch-1'],
}) => AppClaims(
  orgId: 'org-1',
  staffId: 'staff-1',
  staffRole: role,
  branchIds: branchIds,
);

CurrentStaff _staffRow(StaffRole role, {String orgName = 'Iron Temple Gym'}) =>
    CurrentStaff(
      staffId: 'staff-1',
      orgId: 'org-1',
      orgName: orgName,
      fullName: 'Sita Rai',
      email: 'sita@example.com',
      role: role,
      branchIds: const <String>['branch-1'],
    );

/// Sizes the test surface to [size] (one logical pixel per physical pixel)
/// and puts it back afterwards.
void _sizeTo(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Tall enough that the menu's lazily built list has every item on screen, so
/// a test can ask "what does the menu list" and get all of it. A phone-sized
/// surface scrolls, and the items below the fold are not built at all.
const Size _tallSurface = Size(400, 1600);

Future<_FakeAuthRepository> _pumpShell(
  WidgetTester tester,
  StaffRole role, {
  Size size = _tallSurface,
  List<String> branchIds = const <String>['branch-1'],
  Map<String, String> branchNames = const <String, String>{},
  CurrentStaff? staff,
  FakePhoneRepository? phone,
  List<dynamic> extraOverrides = const <dynamic>[],
}) async {
  _sizeTo(tester, size);
  final claims = _claimsFor(role, branchIds: branchIds);
  final repository = _FakeAuthRepository(staff: staff);

  await tester.pumpWidget(
    ProviderScope(
      // A fresh tree every time. Tests that pump one role after another would
      // otherwise reuse the previous Scaffold's state -- including a menu
      // still open -- and the next `_openMenu` would tap the menu, not its
      // button.
      key: UniqueKey(),
      overrides: [
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
        // The branch switcher reads the claims straight off the session, and
        // there is no Supabase client in a widget test.
        claimsProvider.overrideWithValue(claims),
        branchNamesProvider.overrideWithValue(branchNames),
        authRepositoryProvider.overrideWithValue(repository),
        dashboardRepositoryProvider.overrideWithValue(
          _FakeDashboardRepository(),
        ),
        membersRepositoryProvider.overrideWithValue(_FakeMembersRepository()),
        // The Phone entry's badge reads unread counts whenever the menu is
        // open, so a fake stands in or the read would go looking for a client.
        phoneRepositoryProvider.overrideWithValue(
          phone ?? FakePhoneRepository(),
        ),
        ...extraOverrides,
      ],
      child: MaterialApp(theme: appLightTheme, home: const StaffShell()),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

/// The shell's own [Scaffold] -- found from its menu button, because every
/// destination mounts a Scaffold of its own beneath it.
ScaffoldState _shellScaffold(WidgetTester tester) =>
    Scaffold.of(tester.element(find.byKey(staffMenuButtonKey)));

/// What polling screens would read to tell whether they are on screen.
String _activeDestination(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(StaffShell)),
).read(activeStaffDestinationProvider);

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(staffMenuButtonKey));
  await tester.pumpAndSettle();
  expect(_shellScaffold(tester).isDrawerOpen, isTrue);
}

Future<void> _chooseFromMenu(WidgetTester tester, String id) async {
  await _openMenu(tester);
  await tester.tap(find.byKey(staffDrawerItemKey(id)));
  await tester.pumpAndSettle();
}

/// The destination rows the open menu has built, top to bottom.
List<String> _menuItems(WidgetTester tester) => <String>[
  for (final widget in tester.widgetList(
    find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('drawer-');
    }),
  ))
    (widget.key! as ValueKey<String>).value.substring('drawer-'.length),
];

/// The rows painted with the selected background.
List<String> _highlightedItems(WidgetTester tester) {
  final Color selected = appLightTheme.colorScheme.secondaryContainer;
  return <String>[
    for (final id in _menuItems(tester))
      if (tester
          .widgetList<Material>(
            find.descendant(
              of: find.byKey(staffDrawerItemKey(id)),
              matching: find.byType(Material),
            ),
          )
          .any((material) => material.color == selected))
        id,
  ];
}

/// Every destination the side menu lists, in the order it lists them. Opening
/// the menu is part of the assertion -- a destination that is unreachable is
/// not "offered".
Future<List<String>> _menuOrder(WidgetTester tester) async {
  await _openMenu(tester);
  return _menuItems(tester);
}

Future<Set<String>> _offeredDestinations(WidgetTester tester) async =>
    (await _menuOrder(tester)).toSet();

/// The destinations that have an entry in the bottom bar right now.
Set<String> _barDestinations(WidgetTester tester) => <String>{
  for (final destination in staffDestinations)
    if (tester.any(find.byKey(staffDestinationKey(destination.id))))
      destination.id,
};

void main() {
  testWidgets('front_desk is offered the counter, and no reports', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.frontDesk);

    // Messages is here from 2026-09-18. The desk does not hold
    // `viewNotificationLog`, so the destination is offered on
    // `sendAnnouncement` alone (`requiresAny`) and the screen behind it shows
    // the announcements tab only -- see `messages_screen.dart`.
    expect(await _offeredDestinations(tester), <String>{
      'dashboard',
      'check-in',
      'cards',
      'members',
      'visitors',
      'collection',
      'notifications',
      // Task 4.1 (2026-12-10): member requests, desk and up.
      'requests',
      'settings',
    });
  });

  testWidgets('trainer is offered visitors and check-in, not the till', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.trainer);

    expect(await _offeredDestinations(tester), <String>{
      'dashboard',
      'visitors',
      'check-in',
      'settings',
    });
    // Nothing from the other roles' sections either: no Reports and messages
    // heading for a trainer, who has neither.
    final menu = find.byKey(staffDrawerKey);
    expect(
      find.descendant(of: menu, matching: find.text('Front desk')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: menu, matching: find.text('Account')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: menu, matching: find.text('Reports and messages')),
      findsNothing,
    );
  });

  testWidgets('manager gets the front desk plus reports, but not classes', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.manager);

    // `notifications` joined this set on 2026-09-12: the delivery log is
    // owner-and-manager, matching the console's requireRole on /notifications.
    // A front desk's set below is deliberately unchanged by it.
    expect(await _offeredDestinations(tester), <String>{
      'dashboard',
      'check-in',
      'cards',
      'members',
      'visitors',
      'collection',
      'reports',
      'notifications',
      // Staff administration, 2026-12-10 (Task 3.3): owner and manager.
      'staff',
      'phone',
      'requests',
      'settings',
    });
  });

  testWidgets('owner sees the manager surface -- reach is the difference', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.owner);

    // `notifications` joined this set on 2026-09-12: the delivery log is
    // owner-and-manager, matching the console's requireRole on /notifications.
    // A front desk's set below is deliberately unchanged by it.
    expect(await _offeredDestinations(tester), <String>{
      'dashboard',
      'check-in',
      'cards',
      'members',
      'visitors',
      'collection',
      'reports',
      'notifications',
      // Staff administration, 2026-12-10 (Task 3.3): owner and manager.
      'staff',
      'phone',
      'requests',
      'settings',
    });
  });

  testWidgets(
    'the bar is the first four visible destinations, never check-in',
    (tester) async {
      const expectedBar = <StaffRole, Set<String>>{
        StaffRole.frontDesk: <String>{
          'dashboard',
          'members',
          'visitors',
          'collection',
        },
        StaffRole.manager: <String>{
          'dashboard',
          'members',
          'visitors',
          'collection',
        },
        StaffRole.owner: <String>{
          'dashboard',
          'members',
          'visitors',
          'collection',
        },
        StaffRole.trainer: <String>{
          'dashboard',
          'visitors',
          'check-in',
          'settings',
        },
      };

      for (final role in StaffRole.values) {
        await _pumpShell(tester, role);

        expect(
          _barDestinations(tester),
          expectedBar[role],
          reason: '${role.wire} has the wrong bar',
        );
        // Check-in takes no slot from the desk and up: the counter's phone is
        // not the door. A trainer has so few screens that it fits, and it is
        // still not their landing screen.
        expect(
          find.byKey(staffDestinationKey('check-in')),
          role == StaffRole.trainer ? findsOneWidget : findsNothing,
        );
        // Nor does Cards, which is menu-only for the same reason: it is
        // declared after the first four every role is offered.
        expect(find.byKey(staffDestinationKey('cards')), findsNothing);
        expect(
          tester
              .widget<NavigationBar>(find.byKey(staffNavigationBarKey))
              .destinations
              .length,
          lessThanOrEqualTo(maxPrimaryDestinations),
          reason: '${role.wire} would crowd the bar',
        );
      }
    },
  );

  testWidgets('every bar destination is in the menu too -- it lists them all', (
    tester,
  ) async {
    for (final role in StaffRole.values) {
      await _pumpShell(tester, role);

      final bar = _barDestinations(tester);
      expect(await _offeredDestinations(tester), containsAll(bar));
    }
  });

  testWidgets('the menu has no "More" entry any more', (tester) async {
    await _pumpShell(tester, StaffRole.owner);

    expect(find.text('More'), findsNothing);
    await _openMenu(tester);
    expect(find.text('More'), findsNothing);
  });

  testWidgets('every role lands on a screen, never on the check-in keypad', (
    tester,
  ) async {
    for (final role in StaffRole.values) {
      await _pumpShell(tester, role);

      // Home for every role, and never check-in: that is what put an owner
      // in front of a keypad they never asked for.
      expect(
        _activeDestination(tester),
        'dashboard',
        reason: '${role.wire} landed somewhere else',
      );
    }
  });

  testWidgets('the menu button opens the side menu, sectioned by group', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.owner);

    expect(_shellScaffold(tester).isDrawerOpen, isFalse);
    expect(find.byTooltip('Menu'), findsOneWidget);

    await _openMenu(tester);

    final menu = find.byKey(staffDrawerKey);
    expect(menu, findsOneWidget);
    for (final heading in <String>[
      'Front desk',
      'Reports and messages',
      'Account',
    ]) {
      expect(
        find.descendant(of: menu, matching: find.text(heading)),
        findsOneWidget,
        reason: heading,
      );
    }
  });

  testWidgets('the menu lists destinations grouped, in declaration order '
      'within a group', (tester) async {
    await _pumpShell(tester, StaffRole.owner);

    // Check-in is declared after Reports and Messages but belongs to the
    // front desk section, so the menu's order is not the master list's.
    expect(await _menuOrder(tester), <String>[
      'dashboard',
      'members',
      'visitors',
      'collection',
      'check-in',
      'cards',
      'requests',
      'reports',
      'notifications',
      'phone',
      'staff',
      'settings',
    ]);
  });

  testWidgets('the Phone entry wears unread texts plus unseen calls', (
    tester,
  ) async {
    final phone = FakePhoneRepository(
      counts: const PhoneUnreadCounts(sms: 2, calls: 1),
    );
    await _pumpShell(tester, StaffRole.manager, phone: phone);
    // One round trip for both counts.
    expect(phone.count('phoneUnreadCounts'), 1);
    await _openMenu(tester);

    final tile = find.byKey(staffDrawerItemKey('phone'));
    expect(tile, findsOneWidget);
    final badge = find.descendant(of: tile, matching: find.byType(Badge));
    expect(badge, findsOneWidget);
    expect(tester.widget<Badge>(badge).label, isA<Text>());
    expect(
      find.descendant(of: badge, matching: find.text('3')),
      findsOneWidget,
    );
    // Opening the menu reads the count again, once.
    expect(phone.count('phoneUnreadCounts'), 2);
  });

  testWidgets('the Phone dot and badge follow the count: on moving to another '
      'screen and on coming back to the app', (tester) async {
    final phone = FakePhoneRepository(
      counts: const PhoneUnreadCounts(sms: 2, calls: 1),
    );
    await _pumpShell(tester, StaffRole.manager, phone: phone);
    final dot = find.descendant(
      of: find.byKey(staffMenuButtonKey),
      matching: find.byType(Badge),
    );
    // Phone is menu-only, so the menu button says something is waiting.
    expect(dot, findsOneWidget);

    // Dealt with elsewhere (another phone, the console). The next move to
    // another screen reads the count again.
    phone.counts = PhoneUnreadCounts.none;
    await _chooseFromMenu(tester, 'visitors');
    expect(dot, findsNothing);

    // A new text arrives while the app is in the background.
    for (final state in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    phone.counts = const PhoneUnreadCounts(sms: 1, calls: 0);
    final before = phone.count('phoneUnreadCounts');
    await tester.pump(const Duration(minutes: 5));
    expect(
      phone.count('phoneUnreadCounts'),
      before,
      reason: 'nothing polls the count',
    );
    for (final state in <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(dot, findsOneWidget);
  });

  testWidgets('Phone is not read, or badged, for a role not offered it', (
    tester,
  ) async {
    final phone = FakePhoneRepository(
      counts: const PhoneUnreadCounts(sms: 2, calls: 1),
    );
    await _pumpShell(tester, StaffRole.frontDesk, phone: phone);
    await _openMenu(tester);

    expect(find.byKey(staffDrawerItemKey('phone')), findsNothing);
    expect(phone.log, isEmpty);
  });

  testWidgets('the Phone inbox reads nothing until Phone is opened', (
    tester,
  ) async {
    final phone = FakePhoneRepository();
    await _pumpShell(tester, StaffRole.owner, phone: phone);

    // Nothing behind Phone is built, or read, until it is chosen.
    expect(phone.count('phoneConversations'), 0);

    await _chooseFromMenu(tester, 'phone');
    expect(_activeDestination(tester), 'phone');
    expect(phone.count('phoneConversations'), 1);
  });

  testWidgets('a destination is built when first chosen, then kept', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.owner);
    final visitors = find.byType(VisitorLogScreen, skipOffstage: false);
    expect(visitors, findsNothing);

    await _chooseFromMenu(tester, 'visitors');
    await _chooseFromMenu(tester, 'members');

    expect(visitors, findsOneWidget);
  });

  testWidgets('choosing an item closes the menu, then shows that screen', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.owner);
    expect(find.byType(VisitorLogScreen), findsNothing);

    await _openMenu(tester);
    await tester.tap(find.byKey(staffDrawerItemKey('visitors')));
    await tester.pumpAndSettle();

    expect(_shellScaffold(tester).isDrawerOpen, isFalse);
    expect(find.byKey(staffDrawerKey), findsNothing);
    expect(find.widgetWithText(AppBar, 'Visitors'), findsOneWidget);
    expect(find.byType(VisitorLogScreen), findsOneWidget);
  });

  testWidgets('the menu is already closing by the time the screen changes', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.owner);
    await _openMenu(tester);

    await tester.tap(find.byKey(staffDrawerItemKey('visitors')));
    // One frame in: the screen has switched, the menu is mid-slide rather
    // than still fully open and rather than gone.
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.widgetWithText(AppBar, 'Visitors'), findsOneWidget);
    expect(find.byKey(staffDrawerKey), findsOneWidget);
    final drawer = tester.getRect(find.byKey(staffDrawerKey));
    expect(drawer.left, lessThan(0), reason: 'already sliding out');

    await tester.pumpAndSettle();
    expect(_shellScaffold(tester).isDrawerOpen, isFalse);
  });

  testWidgets('tapping the item already on screen just closes the menu', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.owner);

    await _chooseFromMenu(tester, 'dashboard');

    expect(_shellScaffold(tester).isDrawerOpen, isFalse);
    expect(_activeDestination(tester), 'dashboard');
  });

  testWidgets('check-in is reachable from the menu', (tester) async {
    await _pumpShell(tester, StaffRole.owner);

    await _chooseFromMenu(tester, 'check-in');

    expect(find.widgetWithText(AppBar, 'Check-in'), findsOneWidget);
    expect(_shellScaffold(tester).isDrawerOpen, isFalse);
  });

  testWidgets('check-in opens on Today, with History beside it', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.frontDesk);
    await _chooseFromMenu(tester, 'check-in');

    expect(find.byKey(checkInTodayTabKey), findsOneWidget);
    expect(find.text('Scan'), findsOneWidget);

    await tester.tap(find.byKey(checkInHistoryTabKey));
    await tester.pumpAndSettle();
    expect(find.text('Scan'), findsNothing);
    expect(find.text('Yesterday'), findsOneWidget);
  });

  testWidgets('cards is reachable from the menu, and opens its two tabs', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.frontDesk);

    await _chooseFromMenu(tester, 'cards');

    expect(find.widgetWithText(AppBar, 'Cards'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('cards-tab-stock')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('cards-tab-in-use')),
      findsOneWidget,
    );
    expect(_activeDestination(tester), 'cards');
  });

  testWidgets('the menu actually navigates to a destination the bar lacks', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.owner);

    await _chooseFromMenu(tester, 'settings');

    expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
  });

  testWidgets('the menu highlights the screen on display', (tester) async {
    await _pumpShell(tester, StaffRole.owner);

    // Check-in is the case that matters: its index in the menu is not its
    // index in the master list, so a highlight computed from the wrong one
    // lands on a neighbour.
    for (final id in <String>['check-in', 'notifications', 'members']) {
      await _chooseFromMenu(tester, id);
      await _openMenu(tester);

      expect(_highlightedItems(tester), <String>[
        id,
      ], reason: '$id is not the highlighted item');

      // Close it again for the next round.
      _shellScaffold(tester).closeDrawer();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the bar highlights its own tab, and hides on a menu-only '
      'screen', (tester) async {
    await _pumpShell(tester, StaffRole.frontDesk);

    NavigationBar bar() =>
        tester.widget<NavigationBar>(find.byKey(staffNavigationBarKey));
    expect(bar().selectedIndex, 0);

    // A bar destination, chosen from the menu: the bar follows.
    await _chooseFromMenu(tester, 'visitors');
    expect(bar().selectedIndex, 2);

    // Not one of the bar's four. NavigationBar cannot show "nothing
    // selected", and leaving it on Visitors would say the wrong thing.
    await _chooseFromMenu(tester, 'settings');
    expect(find.byKey(staffNavigationBarKey), findsNothing);
    expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);

    // Back to a bar destination: the bar returns, on the right tab.
    await _chooseFromMenu(tester, 'collection');
    expect(bar().selectedIndex, 3);
  });

  testWidgets('the active destination follows the menu and the bar', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.owner);
    expect(_activeDestination(tester), 'dashboard');

    // From the side menu, including one the bar does not have.
    await _chooseFromMenu(tester, 'visitors');
    expect(_activeDestination(tester), 'visitors');
    await _chooseFromMenu(tester, 'check-in');
    expect(_activeDestination(tester), 'check-in');

    // From the bar -- which is hidden on Check-in, so come back by the menu.
    await _chooseFromMenu(tester, 'members');
    await tester.tap(find.byKey(staffDestinationKey('collection')));
    await tester.pumpAndSettle();
    expect(_activeDestination(tester), 'collection');
    expect(find.widgetWithText(AppBar, 'Collection'), findsOneWidget);
  });

  testWidgets('a trainer starts on Home', (tester) async {
    await _pumpShell(tester, StaffRole.trainer);

    expect(_activeDestination(tester), 'dashboard');
  });

  testWidgets('a bar tap still switches screen', (tester) async {
    await _pumpShell(tester, StaffRole.owner);

    await tester.tap(find.byKey(staffDestinationKey('collection')));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Collection'), findsOneWidget);
  });

  testWidgets('the menu header names the gym, the person and their role', (
    tester,
  ) async {
    await _pumpShell(
      tester,
      StaffRole.manager,
      staff: _staffRow(StaffRole.manager),
    );
    await _openMenu(tester);

    final menu = find.byKey(staffDrawerKey);
    for (final text in <String>[
      'Iron Temple Gym',
      'Sita Rai · Branch manager',
    ]) {
      expect(
        find.descendant(of: menu, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
  });

  testWidgets('the branch switcher lives in the menu, not the app bar', (
    tester,
  ) async {
    await _pumpShell(
      tester,
      StaffRole.manager,
      branchIds: const <String>['branch-a', 'branch-b'],
      branchNames: const <String, String>{
        'branch-a': 'Thamel',
        'branch-b': 'Patan',
      },
    );

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byKey(branchSwitcherKey),
      ),
      findsNothing,
    );

    await _openMenu(tester);
    final inMenu = find.descendant(
      of: find.byKey(staffDrawerKey),
      matching: find.byKey(branchSwitcherKey),
    );
    expect(inMenu, findsOneWidget);

    // And it works from there: picking a branch changes the shared scope.
    await tester.tap(inMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Patan').last);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(staffDrawerKey),
        matching: find.text('Patan'),
      ),
      findsOneWidget,
    );
  });

  group('the app bar says which branch is in scope', () {
    Finder inAppBar(String text) => find.descendant(
      of: find.byType(AppBar),
      matching: find.textContaining(text),
    );

    testWidgets('a manager of several branches sees the aggregate, then the '
        'branch they pick', (tester) async {
      await _pumpShell(
        tester,
        StaffRole.manager,
        branchIds: const <String>['branch-a', 'branch-b'],
        branchNames: const <String, String>{
          'branch-a': 'Thamel',
          'branch-b': 'Patan',
        },
      );

      expect(inAppBar('All my branches'), findsOneWidget);
      // The role is the menu header's to show.
      expect(inAppBar('Branch manager'), findsNothing);

      await _openMenu(tester);
      await tester.tap(
        find.descendant(
          of: find.byKey(staffDrawerKey),
          matching: find.byKey(branchSwitcherKey),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Patan').last);
      await tester.pumpAndSettle();
      _shellScaffold(tester).closeDrawer();
      await tester.pumpAndSettle();

      expect(inAppBar('Patan'), findsOneWidget);
      expect(inAppBar('All my branches'), findsNothing);
    });

    testWidgets('an owner of several branches sees "All branches"', (
      tester,
    ) async {
      await _pumpShell(
        tester,
        StaffRole.owner,
        extraOverrides: [
          branchesProvider.overrideWith(
            (ref) async => <Branch>[
              _branch('branch-a', 'Thamel'),
              _branch('branch-b', 'Patan'),
            ],
          ),
        ],
      );

      expect(inAppBar('All branches'), findsOneWidget);
      expect(inAppBar('Owner'), findsNothing);
    });

    testWidgets('a one-branch gym is named by the gym', (tester) async {
      // An owner's claim says "the whole org" whether that is one outlet or
      // fifty, so it is the branch list that says there is only one.
      await _pumpShell(
        tester,
        StaffRole.owner,
        staff: _staffRow(StaffRole.owner),
        extraOverrides: [
          branchesProvider.overrideWith(
            (ref) async => <Branch>[_branch('branch-a', 'Thamel')],
          ),
        ],
      );
      expect(inAppBar('Iron Temple Gym'), findsOneWidget);
      expect(inAppBar('Owner'), findsNothing);
      expect(inAppBar('All branches'), findsNothing);

      // And a front desk assigned to a single branch.
      await _pumpShell(
        tester,
        StaffRole.frontDesk,
        staff: _staffRow(StaffRole.frontDesk),
      );
      expect(inAppBar('Iron Temple Gym'), findsOneWidget);
      expect(inAppBar('Front desk'), findsNothing);
    });

    testWidgets('does not repeat the person, whom the menu header shows', (
      tester,
    ) async {
      await _pumpShell(
        tester,
        StaffRole.manager,
        staff: _staffRow(StaffRole.manager),
      );

      expect(inAppBar('Sita Rai'), findsNothing);
      expect(inAppBar('Branch manager'), findsNothing);
    });
  });

  group('counts on destinations', () {
    Finder badgeIn(Key key) =>
        find.descendant(of: find.byKey(key), matching: find.byType(Badge));

    void setCount(WidgetTester tester, int? count) => ProviderScope.containerOf(
      tester.element(find.byType(StaffShell)),
    ).read(_count.notifier).set(count);

    testWidgets('a bar destination with a count wears it on its icon', (
      tester,
    ) async {
      await _pumpShell(
        tester,
        StaffRole.owner,
        extraOverrides: [
          _destinationsWith(<String>{'visitors'}),
        ],
      );

      final badge = badgeIn(staffDestinationKey('visitors'));
      expect(badge, findsOneWidget);
      expect(
        find.descendant(of: badge, matching: find.text('4')),
        findsOneWidget,
      );
      // The others carry no hook, so no badge.
      expect(badgeIn(staffDestinationKey('members')), findsNothing);

      // And it follows the provider the hook watches; zero is not shown.
      setCount(tester, 0);
      await tester.pumpAndSettle();
      expect(badgeIn(staffDestinationKey('visitors')), findsNothing);
    });

    testWidgets('the menu button has a dot when a menu-only destination has a '
        'count, and loses it when the count clears', (tester) async {
      await _pumpShell(
        tester,
        StaffRole.owner,
        extraOverrides: [
          _destinationsWith(<String>{'settings'}),
        ],
      );

      // `settings` is the sixth destination: not on the bar.
      expect(find.byKey(staffDestinationKey('settings')), findsNothing);
      expect(badgeIn(staffMenuButtonKey), findsOneWidget);

      // The count itself is in the menu.
      await _openMenu(tester);
      expect(
        find.descendant(
          of: find.byKey(staffDrawerItemKey('settings')),
          matching: find.text('4'),
        ),
        findsOneWidget,
      );
      _shellScaffold(tester).closeDrawer();
      await tester.pumpAndSettle();

      setCount(tester, null);
      await tester.pumpAndSettle();
      expect(badgeIn(staffMenuButtonKey), findsNothing);
    });

    testWidgets(
      'a count the bar already shows does not light the menu button',
      (tester) async {
        await _pumpShell(
          tester,
          StaffRole.owner,
          extraOverrides: [
            _destinationsWith(<String>{'visitors'}),
          ],
        );

        expect(badgeIn(staffMenuButtonKey), findsNothing);
      },
    );

    testWidgets('Requests wears its count on the app bar button, not as a '
        'menu dot', (tester) async {
      await _pumpShell(
        tester,
        StaffRole.owner,
        extraOverrides: [
          _destinationsWith(<String>{'requests'}),
        ],
      );

      final action = staffAppBarActionKey('requests');
      expect(
        find.descendant(of: find.byKey(action), matching: find.text('4')),
        findsOneWidget,
      );
      expect(badgeIn(staffMenuButtonKey), findsNothing);

      // It opens Requests, where the button is then not offered.
      await tester.tap(find.byKey(action));
      await tester.pumpAndSettle();
      expect(_activeDestination(tester), 'requests');
      expect(find.byKey(action), findsNothing);
    });

    testWidgets('nothing to count, no dot', (tester) async {
      await _pumpShell(
        tester,
        StaffRole.owner,
        extraOverrides: [_destinationsWith(const <String>{})],
      );

      expect(find.byType(Badge), findsNothing);
    });

    testWidgets(
      'while the bar is hidden, its counts light the menu button too',
      (tester) async {
        await _pumpShell(
          tester,
          StaffRole.owner,
          extraOverrides: [
            _destinationsWith(<String>{'visitors'}),
          ],
        );
        expect(badgeIn(staffMenuButtonKey), findsNothing);

        // A menu-only screen: the bar, and so Visitors' badge, is gone.
        await _chooseFromMenu(tester, 'settings');
        expect(find.byKey(staffNavigationBarKey), findsNothing);
        expect(badgeIn(staffMenuButtonKey), findsOneWidget);

        // Back on a bar screen it is on the bar again, and the dot goes.
        await _chooseFromMenu(tester, 'members');
        expect(badgeIn(staffMenuButtonKey), findsNothing);
        expect(badgeIn(staffDestinationKey('visitors')), findsOneWidget);
      },
    );
  });

  testWidgets('Sign out is in the menu, closes it, and signs out', (
    tester,
  ) async {
    final repository = await _pumpShell(tester, StaffRole.owner);

    // Not in the app bar any more.
    expect(find.byTooltip('Sign out'), findsNothing);

    await _openMenu(tester);
    await tester.tap(find.byKey(staffDrawerSignOutKey));
    await tester.pumpAndSettle();

    expect(repository.signOutCalls, 1);
    expect(_shellScaffold(tester).isDrawerOpen, isFalse);
  });

  testWidgets('a session with no staff role is offered nothing at all', (
    tester,
  ) async {
    // Fails closed on the role, not on the destination list. Settings
    // requires no capability, so gating on capabilities alone would show an
    // unresolved (or misrouted non-staff) session a one-item shell as though
    // it belonged here.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          principalProvider.overrideWithValue(
            const AsyncValue<Principal>.data(Principal.notLinked()),
          ),
          claimsProvider.overrideWithValue(null),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        ],
        child: MaterialApp(theme: appLightTheme, home: const StaffShell()),
      ),
    );
    await tester.pump();

    expect(find.byKey(staffNavigationBarKey), findsNothing);
    expect(find.byKey(staffDestinationKey('settings')), findsNothing);
    expect(tester.takeException(), isNull);

    // The menu is still there -- a session that cannot resolve must keep a
    // way out -- but it lists no destination at all, only the way out.
    await tester.tap(find.byKey(staffMenuButtonKey));
    // `pump`, not `pumpAndSettle`: the body is a spinner, which never settles.
    await tester.pump(const Duration(milliseconds: 500));
    expect(_menuItems(tester), isEmpty);
    expect(find.byKey(staffDrawerSignOutKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the app bar buttons follow what the role is offered', (
    tester,
  ) async {
    await _pumpShell(tester, StaffRole.trainer);
    expect(find.byKey(staffAppBarActionKey('requests')), findsNothing);
    expect(find.byKey(staffAppBarActionKey('check-in')), findsNothing);

    await _pumpShell(tester, StaffRole.frontDesk);
    expect(find.byTooltip('Requests'), findsOneWidget);
    // Check-in is reached from the menu only.
    expect(find.byKey(staffAppBarActionKey('check-in')), findsNothing);
    await tester.tap(find.byKey(staffAppBarActionKey('requests')));
    await tester.pumpAndSettle();
    expect(_activeDestination(tester), 'requests');
    expect(find.byKey(staffAppBarActionKey('requests')), findsNothing);
  });

  test('every staff role reaches at least one destination', () {
    // The shell's own invariant, rather than any one role's: a role whose
    // capabilities match no destination renders an empty bar, which is how
    // the trainer row once would have shipped.
    for (final role in StaffRole.values) {
      expect(
        destinationsFor(capabilitiesFor(role)),
        isNotEmpty,
        reason: '${role.wire} would get an empty navigation bar',
      );
    }
  });

  test('a role with no screens gets the friendly one, and Settings', () {
    expect(
      destinationsFor(const <StaffCapability>{}).map((d) => d.id),
      <String>['no-screens', 'dashboard', 'settings'],
    );
  });

  // 320 px is the narrowest phone the app is meant to fit. The height is not
  // the point of these tests, and it is 720 rather than 568 on purpose: at 320
  // wide the Members screen's own empty state overflows its body below ~700 px
  // tall, which is not the shell's to fix and would fail every test here for a
  // reason that has nothing to do with the menu. The short-height behaviour of
  // the menu itself is in `staff_drawer_test.dart`, where there is no body.
  const phone = Size(320, 720);

  group('on a small phone', () {
    testWidgets('every role fits at 320 px wide, menu closed and open', (
      tester,
    ) async {
      for (final role in StaffRole.values) {
        await _pumpShell(
          tester,
          role,
          size: phone,
          // As awkward as chrome gets: a long gym name, a two-branch scope
          // with a long branch name, and the larger text size people with
          // reading glasses set on a counter phone.
          staff: _staffRow(
            role,
            orgName: 'The Everest Strength and Conditioning Club, Lalitpur',
          ),
          branchIds: const <String>['branch-a', 'branch-b'],
          branchNames: const <String, String>{
            'branch-a': 'Kupondole Heights Training Floor',
            'branch-b': 'Patan',
          },
        );
        expect(tester.takeException(), isNull, reason: '${role.wire} closed');

        await _openMenu(tester);
        expect(tester.takeException(), isNull, reason: '${role.wire} open');
        expect(find.byKey(staffDrawerSignOutKey), findsOneWidget);
        _shellScaffold(tester).closeDrawer();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('large text still fits the menu at 320 px', (tester) async {
      // Taller than `phone`: at 1.6x the Members body needs more room still
      // (same pre-existing limit as above), and what is under test is the menu.
      _sizeTo(tester, const Size(320, 1100));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            principalProvider.overrideWithValue(
              AsyncValue<Principal>.data(
                Principal.staff(_claimsFor(StaffRole.owner)),
              ),
            ),
            claimsProvider.overrideWithValue(_claimsFor(StaffRole.owner)),
            branchNamesProvider.overrideWithValue(const <String, String>{}),
            dashboardRepositoryProvider.overrideWithValue(
              _FakeDashboardRepository(),
            ),
            membersRepositoryProvider.overrideWithValue(
              _FakeMembersRepository(),
            ),
            authRepositoryProvider.overrideWithValue(
              _FakeAuthRepository(
                staff: _staffRow(
                  StaffRole.owner,
                  orgName: 'The Everest Strength and Conditioning Club',
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: appLightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: const StaffShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await _openMenu(tester);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('two mounted destinations with default-tagged FABs do not '
      'collide', (WidgetTester tester) async {
    // The shell keeps every destination mounted, so without HeroMode two
    // Scaffolds carrying a default-tagged FloatingActionButton land in one
    // route subtree and Flutter asserts "multiple heroes share the same tag".
    // That throws in the running app, not only here.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: IndexedStack(
            index: 0,
            children: <Widget>[
              for (final (int i, String label) in <String>[
                'one',
                'two',
              ].indexed)
                HeroMode(
                  enabled: i == 0,
                  child: Scaffold(
                    floatingActionButton: FloatingActionButton(
                      onPressed: () {},
                      child: Text(label),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // No assert thrown is the whole assertion; the count confirms both are
    // genuinely mounted rather than one having been culled (IndexedStack keeps
    // the unselected child offstage, so the finder has to look there).
    expect(tester.takeException(), isNull);
    expect(
      find.byType(FloatingActionButton, skipOffstage: false),
      findsNWidgets(2),
    );
  });

  // Fix round 1 of Tasks 4.1-4.3: trigger (a) of the badge refresh. The menu
  // dot keeps both badge providers alive for the session, so opening the menu
  // is what re-reads them; resume and the slow poll are in
  // `staff_badge_refresh_test.dart`.
  testWidgets('opening the menu re-reads the Requests and Visitors badges', (
    tester,
  ) async {
    final reads = BadgeReads();
    await _pumpShell(
      tester,
      StaffRole.frontDesk,
      extraOverrides: [...badgeOverrides(reads)],
    );
    final int renewals = reads.renewals;
    final int visitors = reads.visitors;
    expect(
      renewals,
      greaterThan(0),
      reason: 'the app bar button reads the badge',
    );

    await _openMenu(tester);

    expect(reads.renewals, renewals + 1);
    expect(reads.pins, greaterThan(0));
    expect(reads.visitors, visitors + 1);
    // Requests: 2 renewals + 1 PIN reset; Visitors: 4 app bookings.
    expect(
      find.descendant(
        of: find.byKey(staffDrawerItemKey('requests')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(staffDrawerItemKey('visitors')),
        matching: find.text('4'),
      ),
      findsOneWidget,
    );
  });
}
