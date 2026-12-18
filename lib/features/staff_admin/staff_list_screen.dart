// Account -> Staff: who can sign in, and which branches they work at.
//
// The console's `/staff` page (`app/(app)/staff/page.tsx` +
// `components/staff/staff-table.tsx`) on a phone: the list, an Invite button
// that opens `invite_staff_sheet.dart`, and a tap that opens the colleague's
// record. Editing and the status toggle live on the record rather than in
// each row, because a phone row has no room for three buttons.
//
// The list is every staff row in the org, as upstream: RLS lets every staff
// role read its colleagues, and the console's list is not branch-filtered
// either. Who may *act* on a row is decided on the record and by RLS.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/data/staff/staff_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/invite_staff_sheet.dart';
import 'package:logfitness_flutter/features/staff_admin/role_editor_screen.dart';
import 'package:logfitness_flutter/features/staff_admin/roles_tab.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_detail_screen.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_trash_screen.dart';

/// A staff member's branches as the console's table prints them.
String staffBranchLabel(StaffMember staff, Map<String, String> branchNames) {
  if (staff.role == StaffRole.owner) return 'All branches';
  final String names = staff.branchIds
      .map((String id) => branchNames[id] ?? 'Unknown')
      .join(', ');
  return names.isEmpty ? '--' : names;
}

/// The name of the role [staff] holds: their gym role (`staff_roles.name`),
/// or the built-in role for their base role when `role_id` is empty. Falls
/// back to the base role's label until the roles load.
String staffRoleName(StaffMember staff, List<StaffRoleOption> roles) =>
    resolveStaffRole(roles, roleId: staff.roleId, baseRole: staff.role)?.name ??
    staffRoleLabel(staff.role);

/// The team list as the console orders it: people in the trash left out,
/// invitations first (they wait for someone to act), otherwise the
/// repository's role-then-name order.
List<StaffMember> teamRows(List<StaffMember> rows) {
  final List<StaffMember> team = rows
      .where((StaffMember r) => r.deletedAt == null)
      .toList();
  // A stable sort: `List.sort` is not, so sort indexes.
  final List<int> order = List<int>.generate(team.length, (int i) => i)
    ..sort((int a, int b) {
      final int byInvite =
          (team[b].status == StaffStatus.invited ? 1 : 0) -
          (team[a].status == StaffStatus.invited ? 1 : 0);
      return byInvite != 0 ? byInvite : a.compareTo(b);
    });
  return <StaffMember>[for (final int i in order) team[i]];
}

/// Branch id to name, from whatever branches have loaded (empty until then).
Map<String, String> branchNamesOf(AsyncValue<List<Branch>> branches) =>
    <String, String>{
      for (final Branch branch in branches.value ?? const <Branch>[])
        branch.id: branch.name,
    };

/// Account -> Staff: the console's Users & Roles, as two tabs. Anyone who may
/// see the team (`staff.view`) sees both; `staff.edit` unlocks the staff
/// controls and `roles.manage` (owners) the role editor. It opens on Staff for
/// everyone (owner decision 2026-12-10; the console opens an owner on Roles).
class StaffListScreen extends ConsumerWidget {
  const StaffListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool canManageRoles = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.manageRoles);
    return DefaultTabController(
      length: 2,
      child: Column(
        children: <Widget>[
          const TabBar(
            tabs: <Widget>[
              Tab(key: ValueKey<String>('staff-tab-staff'), text: 'Staff'),
              Tab(key: ValueKey<String>('staff-tab-roles'), text: 'Roles'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: <Widget>[
                const StaffListTab(),
                Scaffold(
                  floatingActionButton: canManageRoles
                      ? FloatingActionButton.extended(
                          key: const ValueKey<String>('role-add'),
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const RoleEditorScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text('Add role'),
                        )
                      : null,
                  body: const RolesTab(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The Staff tab: the list, Invite, and a tap into a colleague's record.
class StaffListTab extends ConsumerWidget {
  const StaffListTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<StaffMember>> staff = ref.watch(staffListProvider);
    final Map<String, String> branchNames = branchNamesOf(
      ref.watch(branchesProvider),
    );
    final String? myId = ref.watch(staffDisplayProvider).value?.staffId;
    final List<StaffRoleOption> roles =
        ref.watch(staffRolesProvider).value ?? const <StaffRoleOption>[];

    // The console's `canEditStaff` (`staff.edit`) shows Invite.
    final bool canEditStaff = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.editStaff);

    return Scaffold(
      floatingActionButton: canEditStaff
          ? FloatingActionButton.extended(
              key: const ValueKey<String>('staff-invite'),
              onPressed: () => _invite(context),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Add staff'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () {
          ref.invalidate(staffRolesProvider);
          return ref.refresh(staffListProvider.future);
        },
        child: AsyncValueView<List<StaffMember>>(
          skeleton: const SkeletonRows(leading: 40),
          value: staff,
          onRetry: () => ref.invalidate(staffListProvider),
          isEmpty: (List<StaffMember> rows) => rows.isEmpty,
          emptyMessage: 'No staff yet.',
          data: (List<StaffMember> all) {
            final List<StaffMember> rows = teamRows(all);
            final int trashed = all.length - rows.length;
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: rows.length + 1,
              separatorBuilder: (_, int i) => i == 0
                  ? const SizedBox.shrink()
                  : const Divider(height: 1, indent: Brand.spaceMd),
              itemBuilder: (BuildContext context, int index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Brand.spaceMd,
                      Brand.spaceMd,
                      Brand.spaceMd,
                      Brand.spaceSm,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Who can sign in, and which branches they work at.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                        if (trashed > 0)
                          TextButton.icon(
                            key: const ValueKey<String>('staff-trash-open'),
                            onPressed: () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => const StaffTrashScreen(),
                              ),
                            ),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: Text('Trash ($trashed)'),
                          ),
                      ],
                    ),
                  );
                }
                final StaffMember row = rows[index - 1];
                return StaffTile(
                  staff: row,
                  roleName: staffRoleName(row, roles),
                  branchLabel: staffBranchLabel(row, branchNames),
                  isSelf: row.id == myId,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => StaffDetailScreen(staffId: row.id),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _invite(BuildContext context) async {
    final StaffAdminSucceeded? result = await showInviteStaffSheet(context);
    if (result == null || !context.mounted) return;
    await showStaffAdminResult(context, result);
  }
}

/// One row of the staff list.
class StaffTile extends StatelessWidget {
  const StaffTile({
    required this.staff,
    required this.roleName,
    required this.branchLabel,
    required this.isSelf,
    required this.onTap,
    super.key,
  });

  final StaffMember staff;

  /// The gym role's name (see [staffRoleName]).
  final String roleName;
  final String branchLabel;
  final bool isSelf;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey<String>('staff-row-${staff.id}'),
      title: Text(staff.fullName),
      subtitle: Text('$roleName · $branchLabel\n${staff.email}'),
      isThreeLine: true,
      trailing: isSelf
          ? const Text('You')
          : StaffStatusBadge(status: staff.status),
      onTap: onTap,
    );
  }
}

/// The status as the console's badge shows it: filled when active.
class StaffStatusBadge extends StatelessWidget {
  const StaffStatusBadge({required this.status, this.label, super.key});

  final StaffStatus status;

  /// Overrides the status word ("In trash").
  final String? label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool active = status == StaffStatus.active;
    final bool invited = status == StaffStatus.invited;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Brand.spaceSm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: active
            ? scheme.primary
            : invited
            ? null
            : scheme.secondaryContainer,
        border: invited ? Border.all(color: scheme.outline) : null,
        borderRadius: BorderRadius.circular(Brand.radiusSmall),
      ),
      child: Text(
        label ?? status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: active
              ? scheme.onPrimary
              : invited
              ? scheme.onSurface
              : scheme.onSecondaryContainer,
        ),
      ),
    );
  }
}

/// A success sentence: a snackbar, or -- when it carries something to act on
/// (`sticky`) -- a dialog that stays until it is read.
Future<void> showStaffAdminResult(
  BuildContext context,
  StaffAdminSucceeded result,
) async {
  if (!result.sticky) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(result.message),
          duration: const Duration(seconds: 6),
        ),
      );
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      key: const ValueKey<String>('staff-result-dialog'),
      content: Text(result.message),
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
