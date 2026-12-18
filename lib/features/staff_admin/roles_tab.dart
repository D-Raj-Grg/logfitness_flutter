// The Roles tab of Account -> Staff: the console's Users & Roles "Roles" tab
// (`components/staff/roles-tab.tsx`) on a phone.
//
// Two sections, "Default roles" and "Custom roles", one card per role: colour,
// name, "Default" for a built-in role, its access level and permission count,
// the description, and how many active people hold it. Tapping a card opens
// the editor (`role_editor_screen.dart`) -- read-only for a role that is not
// below your own, as on the console, where anyone who can see the team can
// see what a role reaches. Custom roles you may manage carry a delete button,
// behind the console's confirmation, which says how many people move and
// where.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/staff/team_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/role_editor_screen.dart';
import 'package:logfitness_flutter/features/staff_admin/roles_controller.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';

/// The swatch for a stored colour name; an unknown name renders as slate, as
/// the console's `roleColor` does.
Color roleSwatch(String? name) => switch (name) {
  'red' => const Color(0xFFEF4444),
  'orange' => const Color(0xFFF97316),
  'amber' => const Color(0xFFF59E0B),
  'green' => const Color(0xFF16A34A),
  'teal' => const Color(0xFF14B8A6),
  'blue' => const Color(0xFF3B82F6),
  'violet' => const Color(0xFF8B5CF6),
  'pink' => const Color(0xFFEC4899),
  _ => const Color(0xFF64748B),
};

/// The colour's label, for the picker's tooltips.
String roleColorLabel(String name) =>
    name.isEmpty ? name : name[0].toUpperCase() + name.substring(1);

class RolesTab extends ConsumerWidget {
  const RolesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<TeamRole>> roles = ref.watch(teamRolesProvider);
    final bool canManage = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.manageRoles);
    final StaffRole? actorRole = ref.watch(staffRoleProvider);
    bool mayManage(TeamRole role) => canManageTeamRole(
      role,
      actorRole: actorRole,
      hasRolesManage: canManage,
    );

    return RefreshIndicator(
      onRefresh: () => ref.refresh(teamRolesProvider.future),
      child: AsyncValueView<List<TeamRole>>(
        skeleton: const SkeletonRows(count: 5),
        value: roles,
        onRetry: () => ref.invalidate(teamRolesProvider),
        data: (List<TeamRole> all) {
          final List<TeamRole> system = all
              .where((TeamRole r) => r.isSystem)
              .toList(growable: false);
          final List<TeamRole> custom = all
              .where((TeamRole r) => !r.isSystem)
              .toList(growable: false);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              Brand.spaceMd,
              Brand.spaceMd,
              Brand.spaceMd,
              88,
            ),
            children: <Widget>[
              _RoleSection(
                title: 'Default roles',
                description:
                    'Built in — the name is fixed, but you can change what '
                    'each one below your own reaches.',
                roles: system,
                canDelete: (_) => false,
              ),
              const SizedBox(height: Brand.spaceLg),
              _RoleSection(
                title: 'Custom roles',
                description: 'Roles you define for this gym.',
                roles: custom,
                emptyText: canManage
                    ? "No custom roles yet. Add one when a default doesn't "
                          'fit — a trainer who also works the front desk, '
                          'say. Tick any mix of permissions; its access level '
                          'is worked out from them.'
                    : 'No custom roles yet. An owner or manager can add them '
                          'here.',
                canDelete: mayManage,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoleSection extends StatelessWidget {
  const _RoleSection({
    required this.title,
    required this.description,
    required this.roles,
    required this.canDelete,
    this.emptyText,
  });

  final String title;
  final String description;
  final List<TeamRole> roles;
  final bool Function(TeamRole role) canDelete;
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(title, style: theme.textTheme.titleSmall),
        Text(description, style: muted),
        const SizedBox(height: Brand.spaceSm),
        if (roles.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Brand.spaceMd,
              vertical: Brand.spaceLg,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Brand.radiusMedium),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Text(
              emptyText ?? 'None.',
              textAlign: TextAlign.center,
              style: muted,
            ),
          )
        else
          for (final TeamRole role in roles)
            Padding(
              padding: const EdgeInsets.only(bottom: Brand.spaceSm),
              child: RoleCard(role: role, canDelete: canDelete(role)),
            ),
      ],
    );
  }
}

/// One role, as the console's card shows it.
class RoleCard extends ConsumerWidget {
  const RoleCard({required this.role, required this.canDelete, super.key});

  final TeamRole role;
  final bool canDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final bool busy = ref.watch(rolesAdminProvider);
    final int count = role.permissions.length;

    return Card(
      key: ValueKey<String>('role-${role.id}'),
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Brand.radiusMedium),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => RoleEditorScreen(role: role)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            Brand.spaceMd,
            Brand.spaceSm,
            Brand.spaceSm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: roleSwatch(role.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: Brand.spaceSm),
                  Expanded(
                    child: Text(
                      role.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (role.isSystem)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Brand.spaceSm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Brand.radiusSmall),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Text('Default', style: theme.textTheme.labelSmall),
                    ),
                ],
              ),
              const SizedBox(height: Brand.spaceXs),
              Text(
                '${staffLevelLabel(role.baseRole)} · $count '
                '${count == 1 ? 'permission' : 'permissions'}',
                style: muted,
              ),
              if (role.description != null && role.description!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: Brand.spaceXs),
                  child: Text(
                    role.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${role.userCount} '
                      '${role.userCount == 1 ? 'person' : 'people'}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (canDelete)
                    IconButton(
                      key: ValueKey<String>('role-delete-${role.id}'),
                      tooltip: 'Delete role ${role.name}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: busy ? null : () => _delete(context, ref),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final String fallback = staffRoleLabel(role.baseRole);
    final int holders = role.holderCount;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text('Delete the ${role.name} role?'),
        content: Text(
          holders > 0
              ? '$holders ${holders == 1 ? 'person is' : 'people are'} on '
                    'this role, counting invited and inactive staff. They '
                    'keep their account and branches, and move to the '
                    'built-in $fallback role with its permissions. This '
                    'cannot be undone.'
              : "Nobody is on this role, so no one's access changes. This "
                    'cannot be undone.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete role'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final StaffAdminOutcome outcome = await ref
        .read(rolesAdminProvider.notifier)
        .deleteRole(role);
    if (!context.mounted) return;
    switch (outcome) {
      case StaffAdminSucceeded(:final String message):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      case StaffAdminFailed(:final failure):
        showFailureSnackBar(context, failure);
    }
  }
}
