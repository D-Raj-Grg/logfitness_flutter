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
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/data/staff/staff_repository.dart';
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

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required StaffRole role,
  required List<StaffMember> rows,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        staffRoleProvider.overrideWithValue(role),
        staffDisplayProvider.overrideWith((ref) async => _me(role)),
        staffRepositoryProvider.overrideWithValue(_FakeStaffRepository(rows)),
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
      const StaffListScreen(),
      role: StaffRole.owner,
      rows: <StaffMember>[
        _staff('me', role: StaffRole.owner, branches: const <String>[]),
        _staff('fd', status: StaffStatus.invited),
      ],
    );

    expect(find.text('Owner · All branches\nme@example.com'), findsOneWidget);
    expect(find.text('Front desk · Baneshwor\nfd@example.com'), findsOneWidget);
    expect(find.text('Awaiting signup'), findsOneWidget);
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
    expect(find.text('Trainer'), findsWidgets);
    expect(find.text('Pick the one branch they work at.'), findsOneWidget);
  });
}
