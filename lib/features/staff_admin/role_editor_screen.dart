// Create, edit or (for a role that is not below your own) inspect a role: the
// console's `components/staff/role-editor-sheet.tsx` as a full screen,
// because a phone sheet has no room for forty permission rows and a sticky
// footer.
//
// The rules are the console's, and the database's before that (since
// 2026-12-17): a custom role is any mix of permissions -- trainer and front
// desk in one, say -- and its access level is worked out from the ticks
// (`roleLevelFor`, `staff_role_level()`). A built-in role keeps its name and
// level. People edit only roles below their own (`manageableLevels`): an
// owner every role but Owner, a manager front desk and trainer level ones.
// Owner-only keys cannot be ticked; a non-owner cannot add a key they do not
// hold. Saving is `save_staff_role`, which checks all of it again.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/staff/team_role.dart';
import 'package:logfitness_flutter/data/staff/permission_key.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff/staff_permissions.dart';
import 'package:logfitness_flutter/features/staff_admin/roles_controller.dart';
import 'package:logfitness_flutter/features/staff_admin/roles_tab.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';

/// Whether [actorRole] may edit [role] ([role] null: create one): the
/// console's `canManage`, `roles.manage` plus a level below the actor's own.
bool canManageTeamRole(
  TeamRole? role, {
  required StaffRole? actorRole,
  required bool hasRolesManage,
}) {
  if (!hasRolesManage) return false;
  final List<StaffRole> levels = manageableLevels(actorRole);
  return role == null ? levels.isNotEmpty : levels.contains(role.baseRole);
}

class RoleEditorScreen extends ConsumerWidget {
  /// [role] null = create.
  const RoleEditorScreen({this.role, super.key});

  final TeamRole? role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final StaffRole? actorRole = ref.watch(staffRoleProvider);
    final TeamRole? role = this.role;
    final bool readOnly = !canManageTeamRole(
      role,
      actorRole: actorRole,
      hasRolesManage: ref
          .watch(staffCapabilitiesProvider)
          .contains(StaffCapability.manageRoles),
    );
    final String title = readOnly
        ? role?.name ?? 'Role'
        : role != null
        ? 'Edit ${role.name}'
        : 'Add a role';
    final String description = readOnly
        ? role?.baseRole == StaffRole.owner
              ? 'Owners always have everything, so this role cannot be '
                    'changed.'
              : 'What this role can reach. You can only change roles below '
                    'your own.'
        : role?.isSystem ?? false
        ? 'A default role. The name stays; tick what its people can do.'
        : 'Tick anything this role should do. Mix as you like.';
    final AsyncValue<List<PermissionDef>> catalogue = ref.watch(
      permissionCatalogueProvider,
    );

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AsyncValueView<List<PermissionDef>>(
        skeleton: const SkeletonBlocks(count: 6),
        value: catalogue,
        onRetry: () => ref.invalidate(permissionCatalogueProvider),
        data: (List<PermissionDef> permissions) => _RoleForm(
          role: role,
          roles: ref.watch(teamRolesProvider).value ?? const <TeamRole>[],
          permissions: permissions,
          actorRole: actorRole,
          myPermissions: ref.watch(staffPermissionsProvider),
          readOnly: readOnly,
          description: description,
        ),
      ),
    );
  }
}

class _RoleForm extends ConsumerStatefulWidget {
  const _RoleForm({
    required this.role,
    required this.roles,
    required this.permissions,
    required this.actorRole,
    required this.myPermissions,
    required this.readOnly,
    required this.description,
  });

  final TeamRole? role;

  /// Every role, to copy ticks from.
  final List<TeamRole> roles;
  final List<PermissionDef> permissions;
  final StaffRole? actorRole;

  /// The editor's own keys; `null` while unknown.
  final Set<PermissionKey>? myPermissions;
  final bool readOnly;
  final String description;

  @override
  ConsumerState<_RoleForm> createState() => _RoleFormState();
}

class _RoleFormState extends ConsumerState<_RoleForm> {
  late final TextEditingController _name = TextEditingController(
    text: widget.role?.name ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.role?.description ?? '',
  );
  late String _color =
      widget.role != null && kRoleColorNames.contains(widget.role!.color)
      ? widget.role!.color
      : 'teal';

  late Set<String> _selected = <String>{...?widget.role?.permissions};

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _nameLocked => widget.readOnly || (widget.role?.isSystem ?? false);

  List<StaffRole> get _levels => manageableLevels(widget.actorRole);

  /// Why this box cannot be ticked, or `null`. `save_staff_role` refuses the
  /// same.
  String? _blocked(PermissionDef p) {
    final TeamRole? role = widget.role;
    if (!p.allowedRoles.any((StaffRole level) => level != StaffRole.owner)) {
      return 'Owners only';
    }
    if (role != null &&
        role.isSystem &&
        !p.allowedRoles.contains(role.baseRole)) {
      return 'Not for this default role. Add a custom role for this.';
    }
    if (!p.allowedRoles.any(_levels.contains)) {
      return 'Only an owner can give this';
    }
    // One already on the role may stay; it just cannot be added by someone
    // without it.
    final Set<PermissionKey>? mine = widget.myPermissions;
    if (widget.actorRole != StaffRole.owner &&
        !(role?.permissions.contains(p.key) ?? false) &&
        (mine == null || !mine.any((PermissionKey k) => k.wire == p.key))) {
      return 'You do not have this yourself';
    }
    return null;
  }

  bool _isLocked(PermissionDef p) => widget.readOnly || _blocked(p) != null;

  List<PermissionDef> get _ticked => widget.permissions
      .where((PermissionDef p) => _selected.contains(p.key))
      .toList();

  /// A built-in role keeps its level; a custom one gets it from its ticks.
  StaffRole? get _level {
    final TeamRole? role = widget.role;
    if (role != null && role.isSystem) return role.baseRole;
    return roleLevelFor(_ticked.map((PermissionDef p) => p.allowedRoles));
  }

  List<({String grp, List<PermissionDef> items})> get _groups {
    final List<PermissionDef> sorted = <PermissionDef>[...widget.permissions]
      ..sort((PermissionDef a, PermissionDef b) => a.sort.compareTo(b.sort));
    final List<({String grp, List<PermissionDef> items})> out =
        <({String grp, List<PermissionDef> items})>[];
    for (final PermissionDef p in sorted) {
      final int i = out.indexWhere((g) => g.grp == p.grp);
      if (i < 0) {
        out.add((grp: p.grp, items: <PermissionDef>[p]));
      } else {
        out[i].items.add(p);
      }
    }
    return out;
  }

  void _toggle(String key, bool on) => setState(() {
    _selected = <String>{..._selected};
    on ? _selected.add(key) : _selected.remove(key);
  });

  void _setGroup(List<PermissionDef> items, bool on) => setState(() {
    _selected = <String>{..._selected};
    for (final PermissionDef p in items) {
      if (_isLocked(p)) continue;
      on ? _selected.add(p.key) : _selected.remove(p.key);
    }
  });

  /// Adds another role's ticks to these, so "trainer + front desk" is two
  /// taps.
  void _addFrom(TeamRole source) => _setGroup(
    widget.permissions
        .where((PermissionDef p) => source.permissions.contains(p.key))
        .toList(),
    true,
  );

  Future<void> _save() async {
    final TeamRole? role = widget.role;
    final StaffAdminOutcome outcome = await ref
        .read(rolesAdminProvider.notifier)
        .saveRole(
          role: role,
          name: _name.text,
          description: _description.text,
          color: _color,
          permissionKeys: <String>[
            for (final PermissionDef p in _ticked) p.key,
          ],
        );
    if (!mounted) return;
    switch (outcome) {
      case StaffAdminSucceeded(:final String message):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        Navigator.of(context).pop();
      case StaffAdminFailed(:final failure):
        showFailureSnackBar(context, failure);
    }
  }

  /// "Front desk level, worked out from the ticks. ..." `null` for a built-in
  /// role, or while nothing is ticked.
  String? _levelLine() {
    final TeamRole? role = widget.role;
    final StaffRole? level = _level;
    if ((role?.isSystem ?? false) || level == null) return null;
    final StringBuffer line =
        StringBuffer(
          '${staffLevelLabel(level)}, worked out from the ticks. ',
        )..write(
          level == StaffRole.manager
              ? 'People on it can work at several branches, and only an owner '
                    'can manage them.'
              : 'People on it work at one branch.',
        );
    if (role != null && level != role.baseRole && role.holderCount > 0) {
      final int n = role.holderCount;
      line.write(
        ' This moves $n ${n == 1 ? 'person' : 'people'} from '
        '${staffLevelLabel(role.baseRole).toLowerCase()}; they should sign in '
        'again.',
      );
    }
    return line.toString();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final bool pending = ref.watch(rolesAdminProvider);
    final TeamRole? role = widget.role;
    final int onCount = _ticked.length;
    final int availableCount = widget.readOnly
        ? widget.permissions.length
        : widget.permissions.where((PermissionDef p) => !_isLocked(p)).length;
    final String? levelLine = _levelLine();
    final List<TeamRole> copyFrom = widget.roles
        .where(
          (TeamRole r) =>
              r.isSystem && r.id != role?.id && _levels.contains(r.baseRole),
        )
        .toList();

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Brand.spaceMd),
            children: <Widget>[
              Text(widget.description, style: muted),
              const SizedBox(height: Brand.spaceMd),
              TextField(
                key: const ValueKey<String>('role-name'),
                controller: _name,
                enabled: !_nameLocked,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'e.g. Trainer and front desk',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: Brand.spaceSm),
              TextField(
                key: const ValueKey<String>('role-description'),
                controller: _description,
                enabled: !widget.readOnly,
                maxLength: 200,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'What this role is for',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: Brand.spaceMd),
              Text('Colour', style: theme.textTheme.labelLarge),
              const SizedBox(height: Brand.spaceSm),
              Wrap(
                spacing: Brand.spaceSm,
                runSpacing: Brand.spaceSm,
                children: <Widget>[
                  for (final String value in kRoleColorNames)
                    Tooltip(
                      message: roleColorLabel(value),
                      child: InkResponse(
                        key: ValueKey<String>('role-color-$value'),
                        onTap: widget.readOnly
                            ? null
                            : () => setState(() => _color = value),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: roleSwatch(
                              value,
                            ).withValues(alpha: widget.readOnly ? 0.6 : 1),
                            shape: BoxShape.circle,
                            border: _color == value
                                ? Border.all(color: scheme.onSurface, width: 2)
                                : null,
                          ),
                          child: _color == value
                              ? const Icon(
                                  Icons.check,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Brand.spaceLg),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Permissions',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    '$onCount of ${onCount > availableCount ? onCount : availableCount} '
                    'selected',
                    style: muted,
                  ),
                ],
              ),
              if (!widget.readOnly) ...<Widget>[
                const SizedBox(height: Brand.spaceSm),
                Wrap(
                  spacing: Brand.spaceSm,
                  runSpacing: Brand.spaceXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text('Add all from', style: muted),
                    for (final TeamRole source in copyFrom)
                      ActionChip(
                        key: ValueKey<String>('role-add-from-${source.id}'),
                        avatar: const Icon(Icons.add, size: 16),
                        label: Text(source.name),
                        onPressed: () => _addFrom(source),
                      ),
                    TextButton(
                      key: const ValueKey<String>('role-clear-all'),
                      onPressed: onCount == 0
                          ? null
                          : () => _setGroup(widget.permissions, false),
                      child: const Text('Clear all'),
                    ),
                  ],
                ),
              ],
              if (levelLine != null)
                Padding(
                  key: const ValueKey<String>('role-level-line'),
                  padding: const EdgeInsets.only(top: Brand.spaceXs),
                  child: Text(levelLine, style: muted),
                ),
              const SizedBox(height: Brand.spaceSm),
              for (final ({String grp, List<PermissionDef> items}) group
                  in _groups)
                _group(context, group.grp, group.items),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.all(Brand.spaceMd),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: widget.readOnly
                ? SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  )
                : Row(
                    children: <Widget>[
                      Expanded(
                        child: FilledButton(
                          key: const ValueKey<String>('role-save'),
                          onPressed:
                              pending ||
                                  _name.text.trim().isEmpty ||
                                  onCount == 0
                              ? null
                              : _save,
                          child: Text(
                            pending
                                ? 'Saving...'
                                : role != null
                                ? 'Save changes'
                                : 'Create role',
                          ),
                        ),
                      ),
                      const SizedBox(width: Brand.spaceSm),
                      OutlinedButton(
                        onPressed: pending
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _group(BuildContext context, String grp, List<PermissionDef> items) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final List<PermissionDef> editable = items
        .where((PermissionDef p) => !_isLocked(p))
        .toList();
    final bool allOn =
        editable.isNotEmpty &&
        editable.every((PermissionDef p) => _selected.contains(p.key));

    return Padding(
      padding: const EdgeInsets.only(bottom: Brand.spaceSm),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Brand.radiusMedium),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
              padding: const EdgeInsets.only(left: Brand.spaceMd),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      grp.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (editable.isNotEmpty)
                    TextButton(
                      onPressed: () => _setGroup(items, !allOn),
                      child: Text(allOn ? 'Clear' : 'Select all'),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
            ),
            for (final PermissionDef p in items) ...<Widget>[
              const Divider(height: 1),
              Builder(
                builder: (BuildContext context) {
                  final String? reason = widget.readOnly ? null : _blocked(p);
                  return CheckboxListTile(
                    key: ValueKey<String>('perm-${p.key}'),
                    value: _selected.contains(p.key),
                    onChanged: _isLocked(p)
                        ? null
                        : (bool? checked) => _toggle(p.key, checked ?? false),
                    title: Text(p.label),
                    subtitle: reason == null
                        ? null
                        : Row(
                            children: <Widget>[
                              Icon(
                                Icons.lock_outline,
                                size: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: Brand.spaceXs),
                              Flexible(child: Text(reason, style: muted)),
                            ],
                          ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
