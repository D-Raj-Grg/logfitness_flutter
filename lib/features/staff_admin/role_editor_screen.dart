// Create, edit or (without `roles.manage`) inspect a role: the console's
// `components/staff/role-editor-sheet.tsx` as a full screen, because a phone
// sheet has no room for forty permission rows and a sticky footer.
//
// The rules are the console's, and the database's before that: a new role
// starts as a copy of its base role's full reach (front desk by default) and
// can never be based on Owner; a role's base role is fixed once it exists; a
// built-in role keeps its name; a permission outside the base role's
// `allowed_roles` is shown but cannot be ticked ("Not available to ...");
// an owner-based role always keeps `staff.view`, `staff.edit` and
// `roles.manage` ("Owners always keep this"). Saving is `save_staff_role`,
// which checks all of it again.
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
import 'package:logfitness_flutter/features/staff_admin/roles_controller.dart';
import 'package:logfitness_flutter/features/staff_admin/roles_tab.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';

const List<StaffRole> _baseRoles = <StaffRole>[
  StaffRole.owner,
  StaffRole.manager,
  StaffRole.frontDesk,
  StaffRole.trainer,
];

/// Only the built-in Owner role is based on Owner; a new role cannot be.
const List<StaffRole> _newRoleBases = <StaffRole>[
  StaffRole.manager,
  StaffRole.frontDesk,
  StaffRole.trainer,
];

class RoleEditorScreen extends ConsumerWidget {
  /// [role] null = create.
  const RoleEditorScreen({this.role, super.key});

  final TeamRole? role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool readOnly = !ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.manageRoles);
    final TeamRole? role = this.role;
    final String title = readOnly
        ? role?.name ?? 'Role'
        : role != null
        ? 'Edit ${role.name}'
        : 'Add a role';
    final String description = readOnly
        ? 'What this role can reach. Only the owner can change roles.'
        : role?.isSystem ?? false
        ? 'A default role. Its name and base role are fixed, but you can '
              'change what it reaches.'
        : role != null
        ? 'A role keeps its base role for good; everything else can change.'
        : 'Start from a base role, then untick what this role should not do.';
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
          permissions: permissions,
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
    required this.permissions,
    required this.readOnly,
    required this.description,
  });

  final TeamRole? role;
  final List<PermissionDef> permissions;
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
  late StaffRole _baseRole = widget.role?.baseRole ?? StaffRole.frontDesk;

  // A new role starts as a copy of its base role's full reach.
  late Set<String> _selected = widget.role != null
      ? widget.role!.permissions.toSet()
      : _fullReach(StaffRole.frontDesk);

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

  Set<String> _fullReach(StaffRole base) => <String>{
    for (final PermissionDef p in widget.permissions)
      if (p.allowedRoles.contains(base)) p.key,
  };

  bool get _nameLocked => widget.readOnly || (widget.role?.isSystem ?? false);

  // The base role never changes once a role exists: people on it would
  // silently change rank. The database refuses it too.
  bool get _baseLocked => widget.readOnly || widget.role != null;

  bool _isAllowed(PermissionDef p) => p.allowedRoles.contains(_baseRole);
  bool _isPinned(String key) =>
      _baseRole == StaffRole.owner && kOwnerPinnedKeys.contains(key);
  bool _isOn(PermissionDef p) =>
      _isAllowed(p) && (_isPinned(p.key) || _selected.contains(p.key));
  bool _isLocked(PermissionDef p) =>
      widget.readOnly || !_isAllowed(p) || _isPinned(p.key);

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
      if (!_isAllowed(p) || _isPinned(p.key)) continue;
      on ? _selected.add(p.key) : _selected.remove(p.key);
    }
  });

  void _changeBase(StaffRole value) => setState(() {
    _baseRole = value;
    // Start over from the new base role's full reach, as a fresh role does,
    // rather than keeping the overlap with the old one.
    _selected = _fullReach(value);
  });

  Future<void> _save() async {
    final TeamRole? role = widget.role;
    final List<PermissionDef> available = widget.permissions
        .where(_isAllowed)
        .toList();
    final StaffAdminOutcome outcome = await ref
        .read(rolesAdminProvider.notifier)
        .saveRole(
          role: role,
          name: _name.text,
          description: _description.text,
          color: _color,
          baseRole: _baseRole,
          permissionKeys: <String>[
            for (final PermissionDef p in available)
              if (_isOn(p)) p.key,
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

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final bool pending = ref.watch(rolesAdminProvider);
    final TeamRole? role = widget.role;
    final List<PermissionDef> available = widget.permissions
        .where(_isAllowed)
        .toList();
    final int onCount = available.where(_isOn).length;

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
                  hintText: 'e.g. Senior front desk',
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
              const SizedBox(height: Brand.spaceSm),
              DropdownButtonFormField<StaffRole>(
                key: const ValueKey<String>('role-base'),
                initialValue: _baseRole,
                decoration: const InputDecoration(
                  labelText: 'Base role',
                  border: OutlineInputBorder(),
                ),
                items: <DropdownMenuItem<StaffRole>>[
                  for (final StaffRole value
                      in role != null ? _baseRoles : _newRoleBases)
                    DropdownMenuItem<StaffRole>(
                      value: value,
                      child: Text(staffRoleLabel(value)),
                    ),
                ],
                onChanged: _baseLocked
                    ? null
                    : (StaffRole? value) {
                        if (value != null) _changeBase(value);
                      },
              ),
              Padding(
                padding: const EdgeInsets.only(top: Brand.spaceXs),
                child: Text(
                  role != null
                      ? 'Fixed once the role exists. It sets the most this '
                            'role can ever reach, and which branches its '
                            'people need.'
                      : 'Sets the most this role can ever reach, and which '
                            'branches its people need. Permissions below can '
                            'only narrow it. It cannot change later.',
                  style: muted,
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
                    '$onCount of ${available.length} selected',
                    style: muted,
                  ),
                ],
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
                          onPressed: pending || _name.text.trim().isEmpty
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
              CheckboxListTile(
                key: ValueKey<String>('perm-${p.key}'),
                value: _isOn(p),
                onChanged: _isLocked(p)
                    ? null
                    : (bool? checked) => _toggle(p.key, checked ?? false),
                title: Text(p.label),
                subtitle: !_isAllowed(p)
                    ? Text(
                        'Not available to ${staffRoleLabel(_baseRole)}',
                        style: muted,
                      )
                    : _isPinned(p.key)
                    ? Row(
                        children: <Widget>[
                          Icon(
                            Icons.lock_outline,
                            size: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: Brand.spaceXs),
                          Text('Owners always keep this', style: muted),
                        ],
                      )
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
