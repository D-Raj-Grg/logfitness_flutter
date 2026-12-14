// "Edit <name>": a colleague's role and branches. The console's
// `components/staff/edit-staff-dialog.tsx` as a bottom sheet, same copy.
//
// A manager is only ever shown the branches they work at themselves
// (`assignableBranches` upstream); the controller refuses any other with
// "You can only assign branches you work at.", and RLS's `branch_ids <@
// jwt_branch_ids()` refuses it again.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/data/staff/staff_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/invite_staff_sheet.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';

/// Opens the sheet. Resolves to the success sentence once saved, `null` when
/// dismissed.
Future<String?> showStaffAssignmentSheet(
  BuildContext context, {
  required StaffMember staff,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => StaffAssignmentSheet(staff: staff),
  );
}

class StaffAssignmentSheet extends ConsumerStatefulWidget {
  const StaffAssignmentSheet({required this.staff, super.key});

  final StaffMember staff;

  @override
  ConsumerState<StaffAssignmentSheet> createState() =>
      _StaffAssignmentSheetState();
}

class _StaffAssignmentSheetState extends ConsumerState<StaffAssignmentSheet> {
  /// `null` until the roles load; then the role they hold now.
  StaffRoleOption? _picked;

  /// Branch rules follow the base role, whichever role sits on it.
  StaffRole get _role => _picked?.baseRole ?? widget.staff.role;
  late List<String> _branches = List<String>.of(widget.staff.branchIds);
  Map<String, String> _fieldErrors = const <String, String>{};
  String? _error;

  Future<void> _submit() async {
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .updateStaffAssignment(
          widget.staff.id,
          roleId: _picked?.id,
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
    final CurrentStaff? me = ref.watch(staffDisplayProvider).value;
    final List<StaffRoleOption> allRoles =
        ref.watch(staffRolesProvider).value ?? const <StaffRoleOption>[];
    final List<StaffRoleOption> roles = assignableStaffRoles(
      allRoles,
      me?.role,
    );
    _picked ??= resolveStaffRole(
      allRoles,
      roleId: widget.staff.roleId,
      baseRole: widget.staff.role,
    );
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
            Text(
              'Edit ${widget.staff.fullName}',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: Brand.spaceXs),
            Text(
              'Change their role and which branches they work at.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: Brand.spaceSm),
              Text(
                _error!,
                key: const ValueKey<String>('staff-assignment-error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: Brand.spaceMd),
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
                  // A manager can only ever hand out branches they work at.
                  branches: me?.role == StaffRole.owner
                      ? all
                      : all
                            .where(
                              (Branch b) =>
                                  me?.branchIds.contains(b.id) ?? false,
                            )
                            .toList(),
                  selected: _branches,
                  errorText: _fieldErrors[StaffField.branchIds],
                  onChanged: (List<String> next) =>
                      setState(() => _branches = next),
                ),
              ),
            ],
            const SizedBox(height: Brand.spaceMd),
            Text(
              'Permissions follow the role on their next page load. A change '
              'of base role takes full effect the next time they sign in.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Brand.spaceMd),
            FilledButton(
              key: const ValueKey<String>('staff-assignment-submit'),
              onPressed: busy ? null : _submit,
              child: Text(busy ? 'Saving...' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
