// Who is on the member app, on the member list: the "On app" / "Invited" chip
// on each row, the adoption line, and the bulk invite that only an owner or a
// manager is offered.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides list
// stays an untyped literal spread into `overrides:` (TASKS.md, Discovered,
// 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/app_invite.dart';
import 'package:logfitness_flutter/data/members/app_invite_repository.dart';
import 'package:logfitness_flutter/data/members/member_list_query.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/members/member_list_screen.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

import 'app_invite_fakes.dart';

MemberOverview _member(String id, String name) => MemberOverview(
  id: id,
  orgId: 'org-1',
  homeBranchId: 'branch-1',
  homeBranchName: 'Thamel',
  memberCode: 'M-$id',
  fullName: name,
  phone: '9800000000',
  status: MemberStatus.active,
  joinedOn: DateTime.utc(2026, 1, 4),
  duePaisa: 0,
  hasMembershipHistory: true,
);

class _FakeMembersRepository implements MembersRepository {
  _FakeMembersRepository(this.rows);

  final List<MemberOverview> rows;

  @override
  Future<MemberListResult> listMembers(
    MemberListQuery query, {
    List<String>? branchIds,
    MemberSort sort = MemberSort.name,
  }) async => MemberListResult(
    rows: rows
        .skip((query.page - 1) * query.pageSize)
        .take(query.pageSize)
        .toList(),
    total: rows.length,
    page: query.page,
    pageSize: query.pageSize,
  );

  @override
  Future<MemberStatusCounts> memberStatusCounts({
    List<String>? branchIds,
  }) async => const MemberStatusCounts(
    active: 3,
    expiring: 0,
    expired: 0,
    frozen: 0,
    withDues: 0,
  );

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _OnMembers extends ActiveStaffDestination {
  String _id = 'members';

  @override
  String build() => _id;

  @override
  void select(String id) => state = _id = id;
}

Future<void> _pump(
  WidgetTester tester, {
  required FakeAppInviteRepository invites,
  StaffRole role = StaffRole.owner,
  List<MemberOverview>? members,
  bool onMembers = false,
}) async {
  final AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: role,
    branchIds: const <String>['branch-1'],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        membersRepositoryProvider.overrideWithValue(
          _FakeMembersRepository(
            members ??
                <MemberOverview>[
                  _member('m-1', 'Anjali Shrestha'),
                  _member('m-2', 'Bikash Rai'),
                  _member('m-3', 'Chandra Gurung'),
                ],
          ),
        ),
        appInviteRepositoryProvider.overrideWithValue(invites),
        // Home is the first destination; some tests start on Members.
        if (onMembers)
          activeStaffDestinationProvider.overrideWith(_OnMembers.new),
        claimsProvider.overrideWithValue(claims),
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
      ],
      child: const MaterialApp(home: MemberListScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  late FakeAppInviteRepository invites;

  setUp(() {
    invites = FakeAppInviteRepository()
      ..appState = <String, MemberAppState>{
        'm-1': MemberAppState(
          invitedAt: DateTime.utc(2026, 12, 1, 5),
          firstLoginAt: DateTime.utc(2026, 12, 2, 5),
          lastLoginAt: DateTime.utc(2026, 12, 9, 5),
        ),
        'm-2': MemberAppState(invitedAt: DateTime.utc(2026, 12, 8, 5)),
      };
  });

  group('app chips', () {
    testWidgets('signed in is "On app", invited only is "Invited"', (
      tester,
    ) async {
      await _pump(tester, invites: invites);

      expect(find.byKey(const ValueKey<String>('member-on-app')), findsOne);
      expect(find.byKey(const ValueKey<String>('member-invited')), findsOne);
      expect(find.text('On app'), findsOneWidget);
      expect(find.text('Invited'), findsOneWidget);
    });

    testWidgets('the chip is on the right member', (tester) async {
      await _pump(tester, invites: invites);

      // m-3 was never invited: no chip on that row.
      final Finder third = find.ancestor(
        of: find.text('Chandra Gurung'),
        matching: find.byType(MemberTile),
      );
      expect(
        find.descendant(of: third, matching: find.text('On app')),
        findsNothing,
      );
      expect(
        find.descendant(of: third, matching: find.text('Invited')),
        findsNothing,
      );
      final Finder first = find.ancestor(
        of: find.text('Anjali Shrestha'),
        matching: find.byType(MemberTile),
      );
      expect(
        find.descendant(of: first, matching: find.text('On app')),
        findsOneWidget,
      );
    });

    testWidgets('one query for the page, not one per row', (tester) async {
      await _pump(tester, invites: invites);

      expect(invites.stateAsked, hasLength(1));
      expect(invites.stateAsked.single, <String>['m-1', 'm-2', 'm-3']);
    });

    testWidgets('a failed read just drops the chips; the list is still there', (
      tester,
    ) async {
      // The fake throws for anything it was not told about; here the whole
      // state read is made to fail.
      final FakeAppInviteRepository broken = _BrokenState();
      await _pump(tester, invites: broken);

      expect(find.byType(MemberTile), findsNWidgets(3));
      expect(find.text('On app'), findsNothing);
      expect(find.text('Invited'), findsNothing);
    });
  });

  group('adoption line', () {
    testWidgets('counts the active members by app state, on one short line', (
      tester,
    ) async {
      await _pump(tester, invites: invites);

      expect(
        find.textContaining('Active: 120 on app · 14 invited · 30 not invited'),
        findsOneWidget,
      );
      // "Invited" still means not signed in yet, for a screen reader too.
      expect(
        find.bySemanticsLabel(RegExp('14 invited and not signed in yet')),
        findsOneWidget,
      );
    });

    testWidgets('is absent, not an error, when the count cannot be read', (
      tester,
    ) async {
      invites.adoption = null;
      await _pump(tester, invites: invites);

      expect(
        find.byKey(const ValueKey<String>('member-app-adoption')),
        findsNothing,
      );
      expect(find.byType(MemberTile), findsNWidgets(3));
    });
  });

  group('staying current', () {
    testWidgets('pull-to-refresh re-reads the chips and the adoption line', (
      tester,
    ) async {
      await _pump(tester, invites: invites);
      expect(find.text('On app'), findsOneWidget);
      expect(find.text('Invited'), findsOneWidget);
      expect(invites.stateAsked, hasLength(1));
      expect(invites.adoptionReads, 1);

      // Between the first read and the pull, m-2 signed in and 10 more joined.
      invites
        ..appState = <String, MemberAppState>{
          ...invites.appState,
          'm-2': MemberAppState(
            invitedAt: DateTime.utc(2026, 12, 8, 5),
            firstLoginAt: DateTime.utc(2026, 12, 10, 5),
          ),
        }
        ..adoption = const AppAdoption(
          signedIn: 131,
          invitedWaiting: 3,
          notInvited: 30,
        );

      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(invites.stateAsked, hasLength(2));
      expect(invites.adoptionReads, 2);
      // m-1 and m-2 are both on the app now, and nobody is merely invited.
      expect(find.text('On app'), findsNWidgets(2));
      expect(find.text('Invited'), findsNothing);
      expect(find.textContaining('131 on app · 3 invited · '), findsOneWidget);
    });

    testWidgets('coming back to Members re-reads them; leaving does not', (
      tester,
    ) async {
      await _pump(tester, invites: invites, onMembers: true);
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(MemberListScreen)),
      );
      expect(container.read(activeStaffDestinationProvider), 'members');
      expect(invites.stateAsked, hasLength(1));
      expect(invites.adoptionReads, 1);

      invites.appState = <String, MemberAppState>{
        ...invites.appState,
        'm-3': MemberAppState(
          invitedAt: DateTime.utc(2026, 12, 9, 5),
          firstLoginAt: DateTime.utc(2026, 12, 10, 5),
        ),
      };

      // Another destination comes to the front; this screen stays mounted
      // behind it, as in the shell. Going away is not a reason to read.
      container
          .read(activeStaffDestinationProvider.notifier)
          .select('visitors');
      await tester.pumpAndSettle();
      expect(invites.stateAsked, hasLength(1));
      expect(invites.adoptionReads, 1);

      container.read(activeStaffDestinationProvider.notifier).select('members');
      await tester.pumpAndSettle();

      expect(invites.stateAsked, hasLength(2));
      expect(invites.adoptionReads, 2);
      // m-1 and m-3 signed in; m-2 is still only invited.
      expect(find.text('On app'), findsNWidgets(2));
      expect(find.text('Invited'), findsOneWidget);
    });

    testWidgets('chips stay put while a refresh is in flight', (tester) async {
      // A reload that blanked the chips would flash "no chips" on every pull.
      await _pump(tester, invites: invites);
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(MemberListScreen)),
      );

      container
          .read(activeStaffDestinationProvider.notifier)
          .select('visitors');
      await tester.pumpAndSettle();
      container.read(activeStaffDestinationProvider.notifier).select('members');
      // One frame: the invalidation has happened, the answer may not have.
      await tester.pump();

      expect(find.text('On app'), findsOneWidget);
      expect(find.text('Invited'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('loading the next page does not re-ask about rows it has', (
      tester,
    ) async {
      // 40 rows, 25 to a page. Chunks follow the pages, so page two adds one
      // chunk of its own and leaves page one's alone -- a chunk larger than a
      // page would be re-keyed (and its chips dropped) by every page.
      final List<MemberOverview> members = <MemberOverview>[
        for (int i = 1; i <= 40; i++) _member('m-$i', 'Member $i'),
      ];
      await _pump(tester, invites: invites, members: members);
      expect(invites.stateAsked, hasLength(1));
      expect(invites.stateAsked.single, hasLength(25));
      expect(find.text('On app'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -6000));
      await tester.pumpAndSettle();

      expect(invites.stateAsked, hasLength(2));
      expect(invites.stateAsked.first, hasLength(25));
      expect(invites.stateAsked.last, hasLength(15));

      // Back at the top, page one's chip is still there, with no new read.
      await tester.drag(find.byType(ListView), const Offset(0, 6000));
      await tester.pumpAndSettle();
      expect(find.text('On app'), findsOneWidget);
      expect(invites.stateAsked, hasLength(2));
    });
  });

  group('bulk invite', () {
    for (final StaffRole role in <StaffRole>[
      StaffRole.owner,
      StaffRole.manager,
    ]) {
      testWidgets('is offered to ${role.name} in the filter menu', (
        tester,
      ) async {
        await _pump(tester, invites: invites, role: role);

        await tester.tap(
          find.byKey(const ValueKey<String>('member-list-more')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Invite to app'), findsOneWidget);
        await tester.ensureVisible(find.text('Invite to app'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Invite to app'));
        await tester.pumpAndSettle();
        expect(find.text('Invite members to the app'), findsOneWidget);
        expect(find.textContaining('12 members will get it.'), findsOneWidget);
      });
    }

    testWidgets('is not offered to the front desk', (tester) async {
      await _pump(tester, invites: invites, role: StaffRole.frontDesk);

      await tester.tap(find.byKey(const ValueKey<String>('member-list-more')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('member-list-invite-to-app')),
        findsNothing,
      );
      // And the head-count RPC, which refuses a desk, is never called.
      expect(invites.counts, isEmpty);
    });
  });
}

class _BrokenState extends FakeAppInviteRepository {
  @override
  Future<Map<String, MemberAppState>> appStateForMembers(
    List<String> memberIds,
  ) async => throw StateError('members unreadable');
}
