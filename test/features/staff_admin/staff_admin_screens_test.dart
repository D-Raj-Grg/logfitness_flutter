// The staff list, a colleague's record, and the invite sheet: who is shown
// what, in the console's words.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_attendance.dart';
import 'package:logfitness_flutter/data/staff/staff_attendance_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_card.dart';
import 'package:logfitness_flutter/data/staff/staff_cards_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/data/staff/staff_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/invite_staff_sheet.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_detail_screen.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_list_screen.dart';

const String _branchA = 'branch-a';
const String _branchB = 'branch-b';

Branch _branch(String id, String name) => Branch(
  id: id,
  orgId: 'org-1',
  name: name,
  status: BranchStatus.active,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

CurrentStaff _me(StaffRole role) => CurrentStaff(
  staffId: 'me',
  orgId: 'org-1',
  orgName: 'Iron Temple',
  fullName: 'Me',
  email: 'me@example.com',
  role: role,
  branchIds: role == StaffRole.owner
      ? const <String>[]
      : const <String>[_branchA],
);

StaffMember _staff(
  String id, {
  StaffRole role = StaffRole.frontDesk,
  List<String> branches = const <String>[_branchA],
  StaffStatus status = StaffStatus.active,
}) => StaffMember(
  id: id,
  fullName: 'Person $id',
  email: '$id@example.com',
  role: role,
  branchIds: branches,
  status: status,
  createdAt: DateTime.utc(2026, 11, 1),
  invitedAt: DateTime.utc(2026, 11, 1),
);

class _FakeStaffRepository implements StaffRepository {
  _FakeStaffRepository(this.rows);

  final List<StaffMember> rows;

  @override
  Future<List<StaffMember>> listStaff() async => rows;

  /// The built-in four, as `seed_system_staff_roles` names them, plus two
  /// custom roles.
  @override
  Future<List<StaffRoleOption>> listStaffRoles() async =>
      sortStaffRoles(const <StaffRoleOption>[
        StaffRoleOption(
          id: 'r-owner',
          name: 'Owner',
          baseRole: StaffRole.owner,
          isSystem: true,
        ),
        StaffRoleOption(
          id: 'r-manager',
          name: 'Branch manager',
          baseRole: StaffRole.manager,
          isSystem: true,
        ),
        StaffRoleOption(
          id: 'r-fd',
          name: 'Front desk',
          baseRole: StaffRole.frontDesk,
          isSystem: true,
        ),
        StaffRoleOption(
          id: 'r-trainer',
          name: 'Trainer',
          baseRole: StaffRole.trainer,
          isSystem: true,
        ),
        StaffRoleOption(
          id: 'r-senior',
          name: 'Senior desk',
          baseRole: StaffRole.frontDesk,
        ),
        StaffRoleOption(
          id: 'r-area',
          name: 'Area manager',
          baseRole: StaffRole.manager,
        ),
      ]);

  @override
  Future<StaffMember?> getStaff(String id) async {
    for (final StaffMember row in rows) {
      if (row.id == id) return row;
    }
    return null;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeStaffCardsRepository implements StaffCardsRepository {
  _FakeStaffCardsRepository(this.cards);

  final List<StaffCard> cards;

  @override
  Future<List<StaffCard>> listStaffCards(String staffId) async => cards;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeStaffAttendanceRepository implements StaffAttendanceRepository {
  _FakeStaffAttendanceRepository(this.summary, this.shifts);

  final StaffAttendanceSummary? summary;
  final List<StaffShift> shifts;

  @override
  Future<StaffAttendanceSummary?> getStaffAttendanceSummary(
    String staffId, {
    DateTime? from,
    DateTime? to,
  }) async => summary;

  @override
  Future<StaffShiftPage> listStaffAttendance(
    String staffId, {
    DateTime? on,
    DateTime? to,
    List<String>? branchIds,
    int page = 1,
    int pageSize = 25,
  }) async => StaffShiftPage(
    rows: shifts,
    total: shifts.length,
    page: page,
    pageSize: pageSize,
  );

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required StaffRole role,
  required List<StaffMember> rows,
  List<StaffCard> cards = const <StaffCard>[],
  StaffAttendanceSummary? summary,
  List<StaffShift> shifts = const <StaffShift>[],
  Set<StaffCapability>? capabilities,
}) async {
  // Tall enough that the whole record, door card included, is laid out.
  tester.view
    ..physicalSize = const Size(800, 2400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        staffRoleProvider.overrideWithValue(role),
        if (capabilities != null)
          staffCapabilitiesProvider.overrideWithValue(capabilities),
        staffDisplayProvider.overrideWith((ref) async => _me(role)),
        staffRepositoryProvider.overrideWithValue(_FakeStaffRepository(rows)),
        staffCardsRepositoryProvider.overrideWithValue(
          _FakeStaffCardsRepository(cards),
        ),
        staffAttendanceRepositoryProvider.overrideWithValue(
          _FakeStaffAttendanceRepository(summary, shifts),
        ),
        branchesProvider.overrideWith(
          (ref) async => <Branch>[
            _branch(_branchA, 'Baneshwor'),
            _branch(_branchB, 'Lazimpat'),
          ],
        ),
      ],
      child: MaterialApp(home: child),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the list shows role, branches, status and "You"', (
    tester,
  ) async {
    await _pump(
      tester,
      // A shell destination: the shell's Scaffold gives the tabs their
      // Material.
      const Scaffold(body: StaffListScreen()),
      role: StaffRole.owner,
      rows: <StaffMember>[
        _staff('me', role: StaffRole.owner, branches: const <String>[]),
        _staff('fd', status: StaffStatus.invited),
        _staff('senior').copyWith(roleId: 'r-senior'),
      ],
    );

    // The gym role's name, not just the base role.
    expect(
      find.text('Senior desk · Baneshwor\nsenior@example.com'),
      findsOneWidget,
    );

    expect(find.text('Owner · All branches\nme@example.com'), findsOneWidget);
    expect(find.text('Front desk · Baneshwor\nfd@example.com'), findsOneWidget);
    expect(find.text('Invited'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
  });

  testWidgets('a manager is not shown a colleague at another branch', (
    tester,
  ) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'far'),
      role: StaffRole.manager,
      rows: <StaffMember>[
        _staff('far', branches: const <String>[_branchB]),
      ],
    );
    expect(find.text('That staff member could not be found.'), findsOneWidget);
  });

  testWidgets('your own record offers no actions', (tester) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'me'),
      role: StaffRole.owner,
      rows: <StaffMember>[
        _staff('me', role: StaffRole.owner, branches: const <String>[]),
      ],
    );
    expect(find.text('This is you'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('staff-status-toggle')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey<String>('staff-edit')), findsNothing);
  });

  testWidgets('without staff.edit there is no Deactivate', (tester) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'fd'),
      role: StaffRole.manager,
      rows: <StaffMember>[_staff('fd')],
      capabilities: <StaffCapability>{StaffCapability.manageStaff},
    );
    expect(
      find.byKey(const ValueKey<String>('staff-status-toggle')),
      findsNothing,
    );
  });

  testWidgets('a manager may toggle but not edit an owner', (tester) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'boss'),
      role: StaffRole.manager,
      rows: <StaffMember>[
        _staff('boss', role: StaffRole.owner, branches: const <String>[]),
      ],
    );
    // The console shows the toggle for any non-self row and lets the action
    // refuse ("Only an owner can change another owner."); Edit follows
    // assignableRoles, so a manager never sees it on an owner.
    expect(find.byKey(const ValueKey<String>('staff-edit')), findsNothing);
    expect(find.text('Deactivate'), findsOneWidget);
  });

  testWidgets('a manager is offered only front desk and trainer to invite', (
    tester,
  ) async {
    await _pump(
      tester,
      const Scaffold(body: InviteStaffSheet()),
      role: StaffRole.manager,
      rows: const <StaffMember>[],
    );
    await tester.tap(find.byKey(const ValueKey<String>('staff-role')));
    await tester.pumpAndSettle();

    expect(find.text('Owner'), findsNothing);
    expect(find.text('Branch manager'), findsNothing);
    // A custom role built on manager is above a manager's ceiling too.
    expect(find.textContaining('Area manager'), findsNothing);
    expect(find.text('Trainer'), findsWidgets);
    expect(find.text('Senior desk · Front desk level'), findsOneWidget);
    expect(find.text('Default roles'), findsOneWidget);
    expect(find.text('Custom roles'), findsOneWidget);
    expect(find.text('Pick the one branch they work at.'), findsOneWidget);
  });

  testWidgets('the door card shows the live card and who gave it', (
    tester,
  ) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'fd'),
      role: StaffRole.manager,
      rows: <StaffMember>[_staff('fd')],
      cards: <StaffCard>[
        StaffCard(
          id: 'c1',
          orgId: 'org-1',
          staffId: 'fd',
          cardUid: '04A31B2C',
          assignedAt: DateTime.utc(2026, 11, 2, 6),
          assignerName: 'Boss',
        ),
      ],
      summary: const StaffAttendanceSummary(onShift: true),
    );
    expect(
      find.text('04A31B2C · since 02 Nov 2026 · given by Boss'),
      findsOneWidget,
    );
    expect(find.text('Replace card'), findsOneWidget);
    expect(find.text('Revoke'), findsOneWidget);
    expect(find.textContaining('On shift now'), findsOneWidget);
  });

  testWidgets('an invited person cannot be carded yet', (tester) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'fd'),
      role: StaffRole.owner,
      rows: <StaffMember>[_staff('fd', status: StaffStatus.invited)],
    );
    expect(find.text('No card assigned'), findsOneWidget);
    expect(find.text('Assign card'), findsNothing);
    expect(
      find.text('Activate this person before giving them a card.'),
      findsOneWidget,
    );
    // Task 3.4: an invited row's password button is "Activate", as on the
    // console, because setting a password is what creates their account.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('staff-reset-password')),
        matching: find.text('Activate'),
      ),
      findsOneWidget,
    );
  });

  testWidgets("a manager sees a peer manager's card read-only", (tester) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'peer'),
      role: StaffRole.manager,
      rows: <StaffMember>[_staff('peer', role: StaffRole.manager)],
    );
    expect(find.text('No card assigned'), findsOneWidget);
    expect(find.text('Assign card'), findsNothing);
    expect(
      find.text('Activate this person before giving them a card.'),
      findsNothing,
    );
  });

  testWidgets('the Attendance tab says what was worked and lists shifts', (
    tester,
  ) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'fd'),
      role: StaffRole.owner,
      rows: <StaffMember>[_staff('fd')],
      summary: const StaffAttendanceSummary(
        daysInRange: 2,
        minutesInRange: 135,
        forgottenShiftsInRange: 1,
      ),
      shifts: <StaffShift>[
        StaffShift(
          id: 's1',
          orgId: 'org-1',
          staffId: 'fd',
          branchId: _branchA,
          branchName: 'Baneshwor',
          clockedInAt: DateTime.utc(2026, 12, 8, 3),
          attendedOn: DateTime.utc(2026, 12, 8),
          inSource: 'offline_card',
          autoClosed: true,
        ),
      ],
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('staff-attendance-tab')),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Person fd worked 2 days, 2 h 15 min in total from '),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '1 shift has no clock-out, so its time is not counted.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('No clock-out recorded'), findsWidgets);
    expect(find.textContaining('Card (reader was offline)'), findsOneWidget);
  });

  testWidgets('trashed people leave the list; invited come first', (
    tester,
  ) async {
    await _pump(
      tester,
      const Scaffold(body: StaffListScreen()),
      role: StaffRole.owner,
      rows: <StaffMember>[
        _staff('me', role: StaffRole.owner, branches: const <String>[]),
        _staff('active'),
        _staff(
          'gone',
          status: StaffStatus.inactive,
        ).copyWith(deletedAt: DateTime.utc(2026, 12, 18)),
        _staff('new', status: StaffStatus.invited),
      ],
    );

    expect(find.text('Person gone'), findsNothing);
    expect(find.text('Trash (1)'), findsOneWidget);
    final double invitedY = tester.getTopLeft(find.text('Person new')).dy;
    final double ownerY = tester.getTopLeft(find.text('Person me')).dy;
    expect(invitedY, lessThan(ownerY));
  });

  testWidgets('Add staff: Activate now is on, and unticking it invites', (
    tester,
  ) async {
    await _pump(
      tester,
      const Scaffold(body: InviteStaffSheet()),
      role: StaffRole.owner,
      rows: const <StaffMember>[],
    );
    expect(find.text('Add staff'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('invite-staff-password')),
      findsOneWidget,
    );
    expect(find.text('Add and activate'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('invite-staff-activate')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('invite-staff-password')),
      findsNothing,
    );
    expect(find.text('Add and invite'), findsOneWidget);
  });

  testWidgets('a trashed record offers restore, not the usual actions', (
    tester,
  ) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'gone'),
      role: StaffRole.owner,
      rows: <StaffMember>[
        _staff(
          'gone',
          status: StaffStatus.inactive,
        ).copyWith(deletedAt: DateTime.utc(2026, 12, 18)),
      ],
    );
    expect(find.text('In trash'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('staff-status-toggle')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('staff-trash-menu-gone')),
      findsOneWidget,
    );
  });

  testWidgets('an invited record can copy the invite and move to trash', (
    tester,
  ) async {
    await _pump(
      tester,
      const StaffDetailScreen(staffId: 'new'),
      role: StaffRole.owner,
      rows: <StaffMember>[_staff('new', status: StaffStatus.invited)],
    );
    expect(
      find.byKey(const ValueKey<String>('staff-copy-invite')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('staff-move-to-trash')),
      findsOneWidget,
    );
  });
}
