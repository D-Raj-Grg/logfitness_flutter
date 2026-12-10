// One colleague's record: the console's `app/(app)/staff/[id]/page.tsx` on a
// phone. Who they are, and -- for someone the signed-in person may manage --
// Edit (role and branches) and Deactivate / Reactivate.
//
// RLS lets every staff role read every staff row, so the console page is the
// only thing between a colleague's details and someone who should not see
// them, and this screen copies its rule: a manager sees colleagues at their
// own branches (and owners, who work everywhere); anyone else is "not found",
// not "refused", so the screen does not confirm that someone exists
// elsewhere. The destination itself is gated on `manageStaff`.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_assignment_sheet.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_list_screen.dart';

/// Whether [actor] may open [target]'s record, as the console page decides
/// it: owners see everyone; a manager sees owners and anyone sharing a branch.
bool canViewStaffRecord(CurrentStaff actor, StaffMember target) =>
    actor.role == StaffRole.owner ||
    target.role == StaffRole.owner ||
    target.branchIds.any(actor.branchIds.contains);

class StaffDetailScreen extends ConsumerWidget {
  const StaffDetailScreen({required this.staffId, super.key});

  final String staffId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<StaffMember?> target = ref.watch(
      staffMemberProvider(staffId),
    );
    final AsyncValue<CurrentStaff?> actor = ref.watch(staffDisplayProvider);

    return Scaffold(
      appBar: AppBar(title: Text(target.value?.fullName ?? 'Staff')),
      body: AsyncValueView<(StaffMember?, CurrentStaff?)>(
        value: switch ((target, actor)) {
          (
            AsyncData(value: final StaffMember? t),
            AsyncData(value: final CurrentStaff? a),
          ) =>
            AsyncData<(StaffMember?, CurrentStaff?)>((t, a)),
          (AsyncError(:final Object error, :final StackTrace stackTrace), _) ||
          (
            _,
            AsyncError(:final Object error, :final StackTrace stackTrace),
          ) => AsyncError<(StaffMember?, CurrentStaff?)>(error, stackTrace),
          _ => const AsyncLoading<(StaffMember?, CurrentStaff?)>(),
        },
        onRetry: () => ref.invalidate(staffMemberProvider(staffId)),
        isEmpty: ((StaffMember?, CurrentStaff?) pair) =>
            pair.$1 == null ||
            pair.$2 == null ||
            !canViewStaffRecord(pair.$2!, pair.$1!),
        emptyMessage: 'That staff member could not be found.',
        data: ((StaffMember?, CurrentStaff?) pair) =>
            StaffRecord(staff: pair.$1!, actor: pair.$2!),
      ),
    );
  }
}

/// The record itself, once both people are known.
class StaffRecord extends ConsumerWidget {
  const StaffRecord({required this.staff, required this.actor, super.key});

  final StaffMember staff;
  final CurrentStaff actor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Map<String, String> branchNames = branchNamesOf(
      ref.watch(branchesProvider),
    );
    return RefreshIndicator(
      onRefresh: () => ref.refresh(staffMemberProvider(staff.id).future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Brand.spaceMd),
        children: <Widget>[
          StaffRecordHeader(
            staff: staff,
            actor: actor,
            branchLabel: staffBranchLabel(staff, branchNames),
          ),
          const SizedBox(height: Brand.spaceMd),
          StaffDetailsCard(
            staff: staff,
            branchLabel: staffBranchLabel(staff, branchNames),
          ),
        ],
      ),
    );
  }
}

/// Name, status, and the actions this person may take on the record.
class StaffRecordHeader extends ConsumerWidget {
  const StaffRecordHeader({
    required this.staff,
    required this.actor,
    required this.branchLabel,
    super.key,
  });

  final StaffMember staff;
  final CurrentStaff actor;
  final String branchLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final bool busy = ref.watch(staffAdminProvider);
    final bool isSelf = staff.id == actor.staffId;
    final bool canEdit =
        !isSelf && assignableRoles(actor.role).contains(staff.role);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: Brand.spaceSm,
          runSpacing: Brand.spaceXs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(staff.fullName, style: theme.textTheme.titleLarge),
            StaffStatusBadge(status: staff.status),
          ],
        ),
        const SizedBox(height: Brand.spaceXs),
        Text(
          <String>[
            staffRoleLabel(staff.role),
            staff.email,
            if (staff.phone != null && staff.phone!.isNotEmpty) staff.phone!,
            branchLabel,
          ].join(' · '),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: Brand.spaceSm),
        if (isSelf)
          Text(
            'This is you',
            key: const ValueKey<String>('staff-is-self'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else
          Wrap(
            spacing: Brand.spaceSm,
            children: <Widget>[
              if (canEdit)
                OutlinedButton(
                  key: const ValueKey<String>('staff-edit'),
                  onPressed: busy ? null : () => _edit(context),
                  child: const Text('Edit'),
                ),
              OutlinedButton(
                key: const ValueKey<String>('staff-status-toggle'),
                onPressed: busy ? null : () => _toggleStatus(context, ref),
                child: Text(
                  staff.status == StaffStatus.inactive
                      ? 'Reactivate'
                      : 'Deactivate',
                ),
              ),
            ],
          ),
      ],
    );
  }

  Future<void> _edit(BuildContext context) async {
    final String? message = await showStaffAssignmentSheet(
      context,
      staff: staff,
    );
    if (message == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleStatus(BuildContext context, WidgetRef ref) async {
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .setStaffStatus(
          staff.id,
          staff.status == StaffStatus.inactive
              ? StaffStatus.active
              : StaffStatus.inactive,
        );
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

/// The console's "Details" card.
class StaffDetailsCard extends StatelessWidget {
  const StaffDetailsCard({
    required this.staff,
    required this.branchLabel,
    super.key,
  });

  final StaffMember staff;
  final String branchLabel;

  @override
  Widget build(BuildContext context) {
    final DateTime? joined = staff.acceptedAt ?? staff.invitedAt;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Details', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: Brand.spaceSm),
            _Detail(label: 'Role', value: staffRoleLabel(staff.role)),
            _Detail(label: 'Email', value: staff.email),
            _Detail(label: 'Phone', value: staff.phone),
            _Detail(label: 'Branches', value: branchLabel),
            _Detail(
              label: 'Added on',
              value: staff.createdAt == null
                  ? null
                  : formatDate(staff.createdAt!),
            ),
            _Detail(
              label: staff.acceptedAt != null ? 'Signed up on' : 'Invited on',
              value: joined == null ? null : formatDate(joined),
            ),
          ],
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? shown = value == null || value!.isEmpty ? null : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Brand.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            shown ?? '--',
            style: shown == null
                ? theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  )
                : theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
