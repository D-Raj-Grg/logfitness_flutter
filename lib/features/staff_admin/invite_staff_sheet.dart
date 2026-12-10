// "Invite a colleague": the console's `components/staff/invite-staff-form.tsx`
// as a bottom sheet. Copy is the console's, word for word.
//
// The role picker offers only `assignableRoles()` for the signed-in role, so a
// manager is never shown Owner or Branch manager; the controller states the
// same ceiling again and RLS ("owners and managers invite staff") enforces it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';

/// Opens the sheet. Resolves to the success sentence once someone was
/// invited, `null` when the sheet was dismissed.
Future<String?> showInviteStaffSheet(BuildContext context) {
  return showModalBottomSheet<String>(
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
  StaffRole _role = StaffRole.frontDesk;
  List<String> _branches = <String>[];
  Map<String, String> _fieldErrors = const <String, String>{};
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .inviteStaff(
          fullName: _name.text,
          email: _email.text,
          phone: _phone.text,
          role: _role,
          branchIds: _branches,
        );
    if (!mounted) return;
    switch (outcome) {
      case StaffAdminSucceeded(:final String message):
        Navigator.of(context).pop(message);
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
    final List<StaffRole> roles = myRole == null
        ? const <StaffRole>[]
        : assignableRoles(myRole);
    final AsyncValue<List<Branch>> branches = ref.watch(branchesProvider);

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
            Text('Invite a colleague', style: theme.textTheme.titleLarge),
            const SizedBox(height: Brand.spaceXs),
            Text(
              'They sign up with this email address and land straight in '
              'your gym.',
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
              value: _role,
              errorText: _fieldErrors[StaffField.role],
              onChanged: (StaffRole role) => setState(() {
                _role = role;
                _branches = branchesAfterRoleChange(_branches, role);
              }),
            ),
            if (_role != StaffRole.owner) ...<Widget>[
              const SizedBox(height: Brand.spaceMd),
              AsyncValueView<List<Branch>>(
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
            FilledButton(
              key: const ValueKey<String>('invite-staff-submit'),
              onPressed: busy ? null : _submit,
              child: Text(busy ? 'Inviting...' : 'Send invitation'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The role dropdown shared by the invite and edit sheets.
class StaffRolePicker extends StatelessWidget {
  const StaffRolePicker({
    required this.roles,
    required this.value,
    required this.onChanged,
    this.errorText,
    super.key,
  });

  final List<StaffRole> roles;
  final StaffRole value;
  final ValueChanged<StaffRole> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    // A role the picker cannot offer (an edited row's current role, say) is
    // still shown, so the field never renders blank.
    final List<StaffRole> options = <StaffRole>[
      ...roles,
      if (!roles.contains(value)) value,
    ];
    return DropdownButtonFormField<StaffRole>(
      key: const ValueKey<String>('staff-role'),
      initialValue: value,
      decoration: InputDecoration(labelText: 'Role', errorText: errorText),
      items: <DropdownMenuItem<StaffRole>>[
        for (final StaffRole role in options)
          DropdownMenuItem<StaffRole>(
            value: role,
            enabled: roles.contains(role),
            child: Text(staffRoleLabel(role)),
          ),
      ],
      onChanged: (StaffRole? role) {
        if (role != null) onChanged(role);
      },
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
