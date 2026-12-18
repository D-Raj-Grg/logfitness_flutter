// "Add staff": the console's `components/staff/add-staff-sheet.tsx` as a
// bottom sheet. Copy is the console's, word for word.
//
// "Activate now" (ticked by default) sets their password here so they can
// sign in at once -- the gym may have no email set up, and then an
// invitation reaches nobody. Unticked, they are added as Invited.
//
// The role picker offers the gym's roles (`staff_roles`, built-in and custom)
// whose base role is within `assignableRoles()` for the signed-in role, so a
// manager is never shown Owner, Branch manager or a custom role built on
// either; the controller states the same ceiling again and RLS ("owners and
// managers invite staff") plus `a_staff_guard_edit` enforce it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';

/// Opens the sheet. Resolves to the success once someone was added, `null`
/// when the sheet was dismissed.
Future<StaffAdminSucceeded?> showInviteStaffSheet(BuildContext context) {
  return showModalBottomSheet<StaffAdminSucceeded>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const InviteStaffSheet(),
  );
}

class InviteStaffSheet extends ConsumerStatefulWidget {
  const InviteStaffSheet({super.key});

  @override
  ConsumerState<InviteStaffSheet> createState() => _InviteStaffSheetState();
}

class _InviteStaffSheetState extends ConsumerState<InviteStaffSheet> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  /// "Activate now": set a password and make them active straight away.
  bool _activate = true;

  /// Whether a single branch has been ticked for them yet (see [build]).
  bool _branchDefaulted = false;

  /// `null` until the roles load; then the built-in Front desk role, as on
  /// the console, until something else is picked.
  StaffRoleOption? _picked;

  /// Branch rules follow the base role, whichever role sits on it.
  StaffRole get _role => _picked?.baseRole ?? StaffRole.frontDesk;
  List<String> _branches = <String>[];
  Map<String, String> _fieldErrors = const <String, String>{};
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .inviteStaff(
          fullName: _name.text,
          email: _email.text,
          phone: _phone.text,
          roleId: _picked?.id,
          role: _role,
          branchIds: _branches,
          activate: _activate,
          password: _password.text,
          confirm: _confirm.text,
        );
    if (!mounted) return;
    switch (outcome) {
      case final StaffAdminSucceeded success:
        Navigator.of(context).pop(success);
      case StaffAdminFailed(:final failure, :final fieldErrors):
        setState(() {
          _fieldErrors = fieldErrors;
          _error = fieldErrors.isEmpty ? failure.message : null;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool busy = ref.watch(staffAdminProvider);
    final StaffRole? myRole = ref.watch(staffRoleProvider);
    final List<StaffRoleOption> roles = assignableStaffRoles(
      ref.watch(staffRolesProvider).value ?? const <StaffRoleOption>[],
      myRole,
    );
    if (_picked == null && roles.isNotEmpty) {
      _picked = roles.firstWhere(
        (StaffRoleOption r) => r.isSystem && r.baseRole == StaffRole.frontDesk,
        orElse: () => roles.first,
      );
    }
    final AsyncValue<List<Branch>> branches = ref.watch(branchesProvider);
    // A gym with one branch: tick it, there is nothing to choose.
    final List<Branch>? loaded = branches.value;
    if (!_branchDefaulted && loaded != null) {
      _branchDefaulted = true;
      if (loaded.length == 1 && _branches.isEmpty) {
        _branches = <String>[loaded.single.id];
      }
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Brand.spaceMd,
          0,
          Brand.spaceMd,
          Brand.spaceMd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('Add staff', style: theme.textTheme.titleLarge),
            const SizedBox(height: Brand.spaceXs),
            Text(
              'Activate them now with a password, or add them as Invited to '
              'sign up with this email themselves.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: Brand.spaceSm),
              Text(
                _error!,
                key: const ValueKey<String>('invite-staff-error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: Brand.spaceMd),
            TextField(
              key: const ValueKey<String>('invite-staff-name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Name',
                errorText: _fieldErrors[StaffField.fullName],
              ),
            ),
            const SizedBox(height: Brand.spaceSm),
            TextField(
              key: const ValueKey<String>('invite-staff-email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: 'Email',
                errorText: _fieldErrors[StaffField.email],
              ),
            ),
            const SizedBox(height: Brand.spaceSm),
            TextField(
              key: const ValueKey<String>('invite-staff-phone'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone (optional)',
                errorText: _fieldErrors[StaffField.phone],
              ),
            ),
            const SizedBox(height: Brand.spaceSm),
            StaffRolePicker(
              roles: roles,
              value: _picked,
              errorText: _fieldErrors[StaffField.role],
              onChanged: (StaffRoleOption role) => setState(() {
                _picked = role;
                _branches = branchesAfterRoleChange(_branches, role.baseRole);
              }),
            ),
            if (_role != StaffRole.owner) ...<Widget>[
              const SizedBox(height: Brand.spaceMd),
              AsyncValueView<List<Branch>>(
                skeleton: const SkeletonRows(count: 3, horizontalPadding: 0),
                value: branches,
                onRetry: () => ref.invalidate(branchesProvider),
                data: (List<Branch> all) => StaffBranchPicker(
                  role: _role,
                  branches: all,
                  selected: _branches,
                  errorText: _fieldErrors[StaffField.branchIds],
                  onChanged: (List<String> next) =>
                      setState(() => _branches = next),
                ),
              ),
            ],
            const SizedBox(height: Brand.spaceMd),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Brand.radiusMedium),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Brand.spaceSm,
                  0,
                  Brand.spaceSm,
                  Brand.spaceSm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    CheckboxListTile(
                      key: const ValueKey<String>('invite-staff-activate'),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _activate,
                      onChanged: (bool? on) =>
                          setState(() => _activate = on ?? false),
                      title: const Text('Activate now'),
                      subtitle: Text(
                        _activate
                            ? 'Set their password. They can sign in straight '
                                  'away.'
                            : 'They are added as Invited and sign up with '
                                  'this email themselves.',
                      ),
                    ),
                    if (_activate) ...<Widget>[
                      TextField(
                        key: const ValueKey<String>('invite-staff-password'),
                        controller: _password,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: const <String>[
                          AutofillHints.newPassword,
                        ],
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: 'At least 8 characters',
                          errorText: _fieldErrors[StaffField.password],
                        ),
                      ),
                      const SizedBox(height: Brand.spaceSm),
                      TextField(
                        key: const ValueKey<String>('invite-staff-confirm'),
                        controller: _confirm,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: 'Confirm password',
                          errorText: _fieldErrors[StaffField.confirm],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: Brand.spaceMd),
            FilledButton(
              key: const ValueKey<String>('invite-staff-submit'),
              onPressed: busy ? null : _submit,
              child: Text(
                busy
                    ? 'Saving...'
                    : _activate
                    ? 'Add and activate'
                    : 'Add and invite',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The roles [actorRole] may hand out: the console's `assignableRoles()`
/// ceiling applied to each role's base role, so a manager is never offered a
/// custom role built on manager or owner.
List<StaffRoleOption> assignableStaffRoles(
  List<StaffRoleOption> roles,
  StaffRole? actorRole,
) {
  if (actorRole == null) return const <StaffRoleOption>[];
  final List<StaffRole> ceiling = assignableRoles(actorRole);
  return roles
      .where((StaffRoleOption r) => ceiling.contains(r.baseRole))
      .toList(growable: false);
}

/// The role dropdown shared by the invite and edit sheets: the console's
/// `RoleSelect`. Built-in roles under "Default roles", then custom roles
/// under "Custom roles", each annotated with its access level.
class StaffRolePicker extends StatelessWidget {
  const StaffRolePicker({
    required this.roles,
    required this.value,
    required this.onChanged,
    this.errorText,
    super.key,
  });

  /// Already filtered by [assignableStaffRoles].
  final List<StaffRoleOption> roles;
  final StaffRoleOption? value;
  final ValueChanged<StaffRoleOption> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<StaffRoleOption> builtIn = roles
        .where((StaffRoleOption r) => r.isSystem)
        .toList();
    final List<StaffRoleOption> custom = roles
        .where((StaffRoleOption r) => !r.isSystem)
        .toList();

    DropdownMenuItem<String> heading(String text) => DropdownMenuItem<String>(
      enabled: false,
      value: '__$text',
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );

    final bool known =
        value != null && roles.any((StaffRoleOption r) => r.id == value!.id);
    return KeyedSubtree(
      key: const ValueKey<String>('staff-role'),
      // Keyed on the value: `initialValue` is read once, and the default
      // pick arrives only after the roles load.
      child: DropdownButtonFormField<String>(
        key: ValueKey<String>('staff-role-${value?.id}'),
        initialValue: known ? value!.id : null,
        isExpanded: true,
        hint: const Text('Pick a role'),
        decoration: InputDecoration(labelText: 'Role', errorText: errorText),
        selectedItemBuilder: (BuildContext context) => <Widget>[
          for (final DropdownMenuItem<String> item
              in <DropdownMenuItem<String>>[
                heading('Default roles'),
                for (final StaffRoleOption r in builtIn)
                  DropdownMenuItem<String>(value: r.id, child: Text(r.name)),
                if (custom.isNotEmpty) heading('Custom roles'),
                for (final StaffRoleOption r in custom)
                  DropdownMenuItem<String>(value: r.id, child: Text(r.name)),
              ])
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: item.child,
            ),
        ],
        items: <DropdownMenuItem<String>>[
          heading('Default roles'),
          for (final StaffRoleOption r in builtIn)
            DropdownMenuItem<String>(
              key: ValueKey<String>('staff-role-option-${r.id}'),
              value: r.id,
              child: Text(r.name),
            ),
          if (custom.isNotEmpty) heading('Custom roles'),
          for (final StaffRoleOption r in custom)
            DropdownMenuItem<String>(
              key: ValueKey<String>('staff-role-option-${r.id}'),
              value: r.id,
              child: Text('${r.name} · ${staffLevelLabel(r.baseRole)}'),
            ),
        ],
        onChanged: (String? id) {
          for (final StaffRoleOption r in roles) {
            if (r.id == id) onChanged(r);
          }
        },
      ),
    );
  }
}

/// The "Branches" fieldset shared by the invite and edit sheets.
class StaffBranchPicker extends StatelessWidget {
  const StaffBranchPicker({
    required this.role,
    required this.branches,
    required this.selected,
    required this.onChanged,
    this.errorText,
    super.key,
  });

  final StaffRole role;
  final List<Branch> branches;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Branches', style: theme.textTheme.titleSmall),
        const SizedBox(height: Brand.spaceXs),
        Text(
          staffBranchHint(role),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        for (final Branch branch in branches)
          CheckboxListTile(
            key: ValueKey<String>('staff-branch-${branch.id}'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            title: Text(branch.name),
            value: selected.contains(branch.id),
            onChanged: (bool? checked) => onChanged(
              toggleStaffBranch(
                selected,
                branch.id,
                checked: checked ?? false,
                role: role,
              ),
            ),
          ),
        if (errorText != null)
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}
