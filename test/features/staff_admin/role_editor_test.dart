// The role editor after 2026-12-17: no base role picker, any mix of
// permissions, the access level worked out from the ticks, and a manager
// editing only roles below their own with keys they hold themselves.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/staff/permission_key.dart';
import 'package:logfitness_flutter/data/staff/team_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_permissions.dart';
import 'package:logfitness_flutter/features/staff_admin/role_editor_screen.dart';
import 'package:logfitness_flutter/features/staff_admin/roles_controller.dart';

const List<StaffRole> _all = <StaffRole>[
  StaffRole.owner,
  StaffRole.manager,
  StaffRole.frontDesk,
  StaffRole.trainer,
];

const List<PermissionDef> _catalogue = <PermissionDef>[
  PermissionDef(
    key: 'members.view',
    grp: 'Members',
    label: 'See members',
    sort: 1,
    allowedRoles: _all,
  ),
  PermissionDef(
    key: 'trainer_sessions.view',
    grp: 'Training',
    label: 'My sessions',
    sort: 2,
    allowedRoles: _all,
  ),
  PermissionDef(
    key: 'payments.collect',
    grp: 'Money',
    label: 'Take payments',
    sort: 3,
    allowedRoles: <StaffRole>[
      StaffRole.owner,
      StaffRole.manager,
      StaffRole.frontDesk,
    ],
  ),
  PermissionDef(
    key: 'reports.view',
    grp: 'Reports',
    label: 'See reports',
    sort: 4,
    allowedRoles: <StaffRole>[StaffRole.owner, StaffRole.manager],
  ),
  PermissionDef(
    key: 'settings.fees',
    grp: 'Settings',
    label: 'Fees',
    sort: 5,
    allowedRoles: <StaffRole>[StaffRole.owner],
  ),
];

const List<TeamRole> _roles = <TeamRole>[
  TeamRole(
    id: 'r-manager',
    name: 'Branch manager',
    baseRole: StaffRole.manager,
    isSystem: true,
    permissions: <String>['members.view', 'reports.view'],
  ),
  TeamRole(
    id: 'r-fd',
    name: 'Front desk',
    baseRole: StaffRole.frontDesk,
    isSystem: true,
    permissions: <String>['members.view', 'payments.collect'],
  ),
  TeamRole(
    id: 'r-trainer',
    name: 'Trainer',
    baseRole: StaffRole.trainer,
    isSystem: true,
    permissions: <String>['members.view', 'trainer_sessions.view'],
  ),
];

class _ManagerPermissions extends StaffPermissions {
  @override
  Set<PermissionKey>? build() => <PermissionKey>{
    PermissionKey.membersView,
    PermissionKey.paymentsCollect,
    PermissionKey.reportsView,
    PermissionKey.rolesManage,
  };
}

Future<void> _pump(WidgetTester tester, {TeamRole? role}) async {
  tester.view
    ..physicalSize = const Size(800, 2400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        staffRoleProvider.overrideWithValue(StaffRole.manager),
        staffCapabilitiesProvider.overrideWithValue(<StaffCapability>{
          StaffCapability.manageRoles,
        }),
        staffPermissionsProvider.overrideWith(_ManagerPermissions.new),
        permissionCatalogueProvider.overrideWith((ref) async => _catalogue),
        teamRolesProvider.overrideWith((ref) async => _roles),
      ],
      child: MaterialApp(home: RoleEditorScreen(role: role)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a manager mixes trainer and front desk into one role', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Base role'), findsNothing);
    expect(find.text('Owners only'), findsOneWidget);
    expect(find.text('Only an owner can give this'), findsOneWidget);
    // Their own manager role is not offered to copy from.
    expect(
      find.byKey(const ValueKey<String>('role-add-from-r-manager')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey<String>('role-add-from-r-fd')));
    await tester.pumpAndSettle();
    // My sessions is the trainer's, which this manager does not hold.
    expect(find.text('You do not have this yourself'), findsOneWidget);
    expect(
      find.textContaining('Front desk level, worked out from the ticks.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'the Owner role and manager-level roles are read-only to a manager',
    (tester) async {
      await _pump(tester, role: _roles.first);
      expect(
        find.text(
          'What this role can reach. You can only change roles below your own.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('role-save')), findsNothing);
    },
  );

  testWidgets('a role with no ticks cannot be saved', (tester) async {
    await _pump(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('role-name')),
      'Trainer and front desk',
    );
    await tester.pumpAndSettle();
    final FilledButton save = tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('role-save')),
    );
    expect(save.onPressed, isNull);
  });
}
