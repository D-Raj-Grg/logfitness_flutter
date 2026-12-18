// Account -> Staff -> Trash: the console's trash view of the team list
// (`components/staff/team-manager.tsx` with `trash`, and
// `staff-trash-actions.tsx`).
//
// People here cannot sign in and do not show anywhere else; their payments,
// check-ins and sessions are kept. Restore brings someone back as
// Deactivated. Delete forever is for owners and only works for someone with
// no history -- the database keeps everyone else (`guard_staff_hard_delete`
// and the foreign keys).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/data/staff/staff_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_list_screen.dart';

class StaffTrashScreen extends ConsumerWidget {
  const StaffTrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<StaffMember>> staff = ref.watch(staffListProvider);
    final Map<String, String> branchNames = branchNamesOf(
      ref.watch(branchesProvider),
    );
    final List<StaffRoleOption> roles =
        ref.watch(staffRolesProvider).value ?? const <StaffRoleOption>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Trash')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(staffListProvider.future),
        child: AsyncValueView<List<StaffMember>>(
          skeleton: const SkeletonRows(leading: 40),
          value: staff,
          onRetry: () => ref.invalidate(staffListProvider),
          isEmpty: (List<StaffMember> rows) =>
              rows.every((StaffMember r) => r.deletedAt == null),
          emptyMessage: 'The trash is empty.',
          data: (List<StaffMember> all) {
            final List<StaffMember> rows = all
                .where((StaffMember r) => r.deletedAt != null)
                .toList(growable: false);
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: Brand.spaceLg),
              itemCount: rows.length + 1,
              separatorBuilder: (_, int i) => i == 0
                  ? const SizedBox.shrink()
                  : const Divider(height: 1, indent: Brand.spaceMd),
              itemBuilder: (BuildContext context, int index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.all(Brand.spaceMd),
                    child: Text(
                      'People in the trash cannot sign in and do not show '
                      'anywhere else. Their payments, check-ins and sessions '
                      'are kept.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                final StaffMember row = rows[index - 1];
                return ListTile(
                  key: ValueKey<String>('staff-trash-row-${row.id}'),
                  title: Text(row.fullName),
                  subtitle: Text(
                    '${staffRoleName(row, roles)} · '
                    '${staffBranchLabel(row, branchNames)}\n${row.email}',
                  ),
                  isThreeLine: true,
                  trailing: StaffTrashActions(staff: row),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Restore, and for owners Delete forever, behind a confirmation each. Shown
/// only to someone who may act on [staff]; the database refuses the rest.
class StaffTrashActions extends ConsumerWidget {
  const StaffTrashActions({required this.staff, this.popOnDelete, super.key});

  final StaffMember staff;

  /// Leave this screen once they are gone for good (their own record).
  final bool? popOnDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final StaffRole? myRole = ref.watch(staffRoleProvider);
    final bool canEdit =
        myRole != null &&
        ref
            .watch(staffCapabilitiesProvider)
            .contains(StaffCapability.editStaff) &&
        assignableRoles(myRole).contains(staff.role);
    if (!canEdit) return const SizedBox.shrink();
    final bool busy = ref.watch(staffAdminProvider);

    return PopupMenuButton<String>(
      key: ValueKey<String>('staff-trash-menu-${staff.id}'),
      enabled: !busy,
      tooltip: 'Trash actions',
      onSelected: (String action) => action == 'restore'
          ? _restore(context, ref)
          : _deleteForever(context, ref),
      itemBuilder: (_) => <PopupMenuEntry<String>>[
        const PopupMenuItem<String>(
          key: ValueKey<String>('staff-restore'),
          value: 'restore',
          child: ListTile(
            leading: Icon(Icons.restore),
            title: Text('Restore'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        if (myRole == StaffRole.owner)
          PopupMenuItem<String>(
            key: const ValueKey<String>('staff-delete-forever'),
            value: 'delete',
            child: ListTile(
              leading: Icon(
                Icons.delete_forever_outlined,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                'Delete forever',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              contentPadding: EdgeInsets.zero,
            ),
          ),
      ],
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final bool ok = await confirmStaffAction(
      context,
      title: 'Restore ${staff.fullName}?',
      body:
          'They come back to the team list as Deactivated. Use Reactivate on '
          'their record when they should sign in again.',
      confirm: 'Restore',
    );
    if (!ok || !context.mounted) return;
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .restoreStaff(staff.id);
    if (!context.mounted) return;
    _report(context, outcome);
  }

  Future<void> _deleteForever(BuildContext context, WidgetRef ref) async {
    final bool ok = await confirmStaffAction(
      context,
      title: 'Delete ${staff.fullName} forever?',
      body:
          'This cannot be undone. Their staff card and clock-in history go '
          'with them. If they have taken payments, checked members in or run '
          'sessions, they stay in the trash instead.',
      confirm: 'Delete forever',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .deleteStaffForever(staff.id);
    if (!context.mounted) return;
    _report(context, outcome);
    if (outcome is StaffAdminSucceeded && (popOnDelete ?? false)) {
      Navigator.of(context).pop();
    }
  }

  void _report(BuildContext context, StaffAdminOutcome outcome) {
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

/// A yes/no confirmation in the console's words. `true` only on the confirm
/// button.
Future<bool> confirmStaffAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  bool destructive = false,
}) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
      return AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey<String>('staff-confirm'),
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirm),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
