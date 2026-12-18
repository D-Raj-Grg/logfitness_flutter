// One colleague's record: the console's `app/(app)/staff/[id]/page.tsx` on a
// phone. Who they are, and -- for someone the signed-in person may manage --
// Edit (role and branches), Reset password / Activate (Task 3.4) and
// Deactivate / Reactivate; then their door card,
// last clock-in, and an Attendance tab of their own shifts (Task 3.2).
//
// RLS lets every staff role read every staff row, so the console page is the
// only thing between a colleague's details and someone who should not see
// them, and this screen copies its rule: a manager sees colleagues at their
// own branches (and owners, who work everywhere); anyone else is "not found",
// not "refused", so the screen does not confirm that someone exists
// elsewhere. The destination itself is gated on `manageStaff`.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/staff/staff_attendance.dart';
import 'package:logfitness_flutter/data/staff/staff_card.dart';
import 'package:logfitness_flutter/data/staff/staff_member.dart';
import 'package:logfitness_flutter/data/staff/staff_role.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/validation/staff_form.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/reason_dialog.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff_admin/reset_password_sheet.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_admin_controller.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_assignment_sheet.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_card_sheet.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_list_screen.dart';
import 'package:logfitness_flutter/features/staff_admin/staff_trash_screen.dart';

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
        skeleton: const SkeletonRows(count: 6),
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

/// The record itself, once both people are known: the header, then a
/// Details tab (details, last clock-in, door card) and an Attendance tab.
///
/// The date window is shared by the "Last clock-in" tile's totals and the
/// Attendance tab, as on the console: the last 30 days by default.
class StaffRecord extends ConsumerStatefulWidget {
  const StaffRecord({required this.staff, required this.actor, super.key});

  final StaffMember staff;
  final CurrentStaff actor;

  @override
  ConsumerState<StaffRecord> createState() => _StaffRecordState();
}

class _StaffRecordState extends ConsumerState<StaffRecord> {
  late DateTime _to = todayInOrgTimezone();
  late DateTime _on = _to.subtract(const Duration(days: 29));
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final StaffMember staff = widget.staff;
    final Map<String, String> branchNames = branchNamesOf(
      ref.watch(branchesProvider),
    );
    final String branchLabel = staffBranchLabel(staff, branchNames);
    // The record's attendance and door card read with `staff.view`, as on
    // the console's `/staff/[id]`; changing the card needs `staff.edit`
    // (`StaffDoorCardTile`).
    final bool showAttendance = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.manageStaff);

    final Widget details = RefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(staffCardsProvider(staff.id))
          ..invalidate(staffAttendanceSummaryProvider)
          ..invalidate(staffMemberProvider(staff.id));
        await ref.read(staffMemberProvider(staff.id).future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Brand.spaceMd),
        children: <Widget>[
          StaffDetailsCard(
            staff: staff,
            roleName: staffRoleName(
              staff,
              ref.watch(staffRolesProvider).value ?? const <StaffRoleOption>[],
            ),
            branchLabel: branchLabel,
          ),
          if (showAttendance) ...<Widget>[
            const SizedBox(height: Brand.spaceSm),
            StaffLastClockInTile(
              staffId: staff.id,
              on: _on,
              to: _to,
              onTap: () => DefaultTabController.of(context).animateTo(1),
            ),
            const SizedBox(height: Brand.spaceSm),
            StaffDoorCardTile(staff: staff, actor: widget.actor),
          ],
        ],
      ),
    );

    final Widget header = Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceMd,
        Brand.spaceMd,
        0,
      ),
      child: StaffRecordHeader(
        staff: staff,
        actor: widget.actor,
        branchLabel: branchLabel,
      ),
    );

    if (!showAttendance) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          header,
          Expanded(child: details),
        ],
      );
    }

    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            header,
            const TabBar(
              tabs: <Widget>[
                Tab(text: 'Details'),
                Tab(
                  key: ValueKey<String>('staff-attendance-tab'),
                  text: 'Attendance',
                ),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: <Widget>[
                  details,
                  StaffAttendanceTab(
                    staff: staff,
                    on: _on,
                    to: _to,
                    page: _page,
                    // A manager sees shifts at their own branches, as every
                    // report is scoped; an owner sees all.
                    branchIds: widget.actor.role == StaffRole.owner
                        ? null
                        : widget.actor.branchIds,
                    showBranch:
                        widget.actor.role == StaffRole.owner ||
                        widget.actor.branchIds.length > 1,
                    onRange: (DateTime on, DateTime to) => setState(() {
                      // A backwards range is a typo, not a question.
                      _on = on.isAfter(to) ? to : on;
                      _to = on.isAfter(to) ? on : to;
                      _page = 1;
                    }),
                    onPage: (int page) => setState(() => _page = page),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where an invited colleague signs up: the console's `/signup`.
const String kStaffSignupUrl = 'https://app.lordofgyms.com/signup';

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
    final bool mayEditStaff = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.editStaff);
    // The console's `canEdit`: `staff.edit`, not yourself, and within the
    // role ceiling.
    final bool canEdit =
        mayEditStaff &&
        !isSelf &&
        assignableRoles(actor.role).contains(staff.role);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: Brand.spaceSm,
          runSpacing: Brand.spaceXs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(staff.fullName, style: theme.textTheme.titleLarge),
            StaffStatusBadge(
              status: staff.status,
              label: staff.deletedAt != null ? 'In trash' : null,
            ),
          ],
        ),
        const SizedBox(height: Brand.spaceXs),
        Text(
          <String>[
            staffRoleName(
              staff,
              ref.watch(staffRolesProvider).value ?? const <StaffRoleOption>[],
            ),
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
        else if (staff.deletedAt != null)
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'In the trash: they cannot sign in.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              StaffTrashActions(staff: staff, popOnDelete: true),
            ],
          )
        else
          Wrap(
            spacing: Brand.spaceSm,
            runSpacing: Brand.spaceXs,
            children: <Widget>[
              if (canEdit && staff.status == StaffStatus.invited)
                OutlinedButton.icon(
                  key: const ValueKey<String>('staff-copy-invite'),
                  onPressed: () => _copyInvite(context, actor),
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copy invite'),
                ),
              if (canEdit)
                OutlinedButton(
                  key: const ValueKey<String>('staff-edit'),
                  onPressed: busy ? null : () => _edit(context),
                  child: const Text('Edit'),
                ),
              if (canEdit)
                OutlinedButton(
                  key: const ValueKey<String>('staff-reset-password'),
                  onPressed: busy ? null : () => _resetPassword(context),
                  child: Text(
                    staff.status == StaffStatus.invited
                        ? 'Activate'
                        : 'Reset password',
                  ),
                ),
              // `staff.edit` too, but not the role ceiling: the action itself
              // refuses that, as on the console.
              if (mayEditStaff)
                OutlinedButton(
                  key: const ValueKey<String>('staff-status-toggle'),
                  onPressed: busy ? null : () => _toggleStatus(context, ref),
                  child: Text(
                    staff.status == StaffStatus.inactive
                        ? 'Reactivate'
                        : 'Deactivate',
                  ),
                ),
              if (canEdit)
                OutlinedButton.icon(
                  key: const ValueKey<String>('staff-move-to-trash'),
                  onPressed: busy ? null : () => _trash(context, ref),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Move to trash'),
                ),
            ],
          ),
      ],
    );
  }

  /// The invitation as text for WhatsApp or SMS: the gym may have no email
  /// set up, and then nothing else tells them where to sign up.
  Future<void> _copyInvite(BuildContext context, CurrentStaff actor) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            'Hi ${staff.fullName}, you have been added to the '
            '${actor.orgName} team. Sign up at $kStaffSignupUrl using this '
            'email: ${staff.email}',
      ),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Invite copied. Paste it into a message to them.'),
        ),
      );
  }

  Future<void> _trash(BuildContext context, WidgetRef ref) async {
    final bool ok = await confirmStaffAction(
      context,
      title: 'Move ${staff.fullName} to the trash?',
      body:
          'They lose access, cannot sign in, and leave the team list. Their '
          'payments, check-ins and sessions stay. You can restore them from '
          'the trash.',
      confirm: 'Move to trash',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .trashStaff(staff.id);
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

  Future<void> _resetPassword(BuildContext context) async {
    final String? message = await showResetPasswordSheet(context, staff: staff);
    if (message == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 8)),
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
    required this.roleName,
    required this.branchLabel,
    super.key,
  });

  final StaffMember staff;
  final String roleName;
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
            _Detail(label: 'Role', value: roleName),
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

/// Whether [actor] may card [target], as the console page decides it and
/// `assign_staff_card` enforces it: an owner anyone, themselves included; a
/// manager only front desk and trainers who share a branch with them.
bool canManageStaffCard(CurrentStaff actor, StaffMember target) =>
    actor.role == StaffRole.owner ||
    (actor.role == StaffRole.manager &&
        target.id != actor.staffId &&
        target.role != StaffRole.owner &&
        target.role != StaffRole.manager &&
        target.branchIds.any(actor.branchIds.contains));

/// The console's `lastVisitLabel`: how long ago, in words.
String lastClockInLabel(DateTime lastOn, DateTime today) {
  final int days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(lastOn.year, lastOn.month, lastOn.day)).inDays;
  if (days <= 0) return 'Today';
  if (days == 1) return 'Yesterday';
  return '$days days ago';
}

/// "Last clock-in", the console's stat tile. Opens the Attendance tab.
class StaffLastClockInTile extends ConsumerWidget {
  const StaffLastClockInTile({
    required this.staffId,
    required this.on,
    required this.to,
    required this.onTap,
    super.key,
  });

  final String staffId;
  final DateTime on;
  final DateTime to;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<StaffAttendanceSummary?> summary = ref.watch(
      staffAttendanceSummaryProvider((staffId: staffId, on: on, to: to)),
    );
    final StaffAttendanceSummary? s = summary.value;
    final String value = summary.hasError
        ? 'Could not load'
        : s == null
        ? (summary.isLoading ? 'Loading…' : 'Never')
        : s.onShift
        ? 'On shift now'
        : s.lastClockInAt != null
        ? formatDateTime(s.lastClockInAt!)
        : 'Never';
    final String hint = s != null && s.onShift && s.lastClockInAt != null
        ? 'Clocked in at ${formatTime(s.lastClockInAt!)}'
        : s?.lastAttendedOn != null
        ? '${lastClockInLabel(s!.lastAttendedOn!, todayInOrgTimezone())} · see all shifts'
        : 'No card taps yet';

    return Card(
      child: ListTile(
        key: const ValueKey<String>('staff-last-clock-in'),
        leading: const Icon(Icons.schedule_outlined),
        title: const Text('Last clock-in'),
        subtitle: Text('$value\n$hint'),
        isThreeLine: true,
        onTap: onTap,
      ),
    );
  }
}

/// "Door card": the console's `StaffCardAccess`.
class StaffDoorCardTile extends ConsumerWidget {
  const StaffDoorCardTile({
    required this.staff,
    required this.actor,
    super.key,
  });

  final StaffMember staff;
  final CurrentStaff actor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final AsyncValue<List<StaffCard>> cards = ref.watch(
      staffCardsProvider(staff.id),
    );
    final bool busy = ref.watch(staffAdminProvider);
    // The console's `canManageCard`: `staff.edit` and who may card whom.
    final bool canManage =
        ref
            .watch(staffCapabilitiesProvider)
            .contains(StaffCapability.manageStaffCards) &&
        canManageStaffCard(actor, staff);

    if (cards.hasError && !cards.hasValue) {
      return Card(
        child: ListTile(
          key: const ValueKey<String>('staff-door-card'),
          title: const Text('Door card'),
          subtitle: const Text(
            'The card details could not be loaded. Refresh the page to try '
            'again.',
          ),
          onTap: () => ref.invalidate(staffCardsProvider(staff.id)),
        ),
      );
    }

    final List<StaffCard> rows = cards.value ?? const <StaffCard>[];
    StaffCard? live;
    for (final StaffCard card in rows) {
      if (card.isLive) {
        live = card;
        break;
      }
    }
    final StaffCard? lastRevoked = live == null && rows.isNotEmpty
        ? rows.first
        : null;

    final String summary = !cards.hasValue
        ? 'Loading…'
        : live != null
        ? '${live.cardUid} · since ${formatDate(live.assignedAt)}'
              '${live.assignerName != null ? ' · given by ${live.assignerName}' : ''}'
        : lastRevoked?.revokedAt != null
        ? 'No card. The last one was revoked on '
              '${formatDate(lastRevoked!.revokedAt!)}'
              '${lastRevoked.revokeReason != null && lastRevoked.revokeReason!.isNotEmpty ? ' (${lastRevoked.revokeReason})' : ''}.'
        : 'No card assigned';

    return Card(
      child: Padding(
        key: const ValueKey<String>('staff-door-card'),
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Door card', style: theme.textTheme.titleMedium),
            const SizedBox(height: Brand.spaceXs),
            Text(
              summary,
              key: const ValueKey<String>('staff-door-card-summary'),
            ),
            if (canManage && cards.hasValue) ...<Widget>[
              const SizedBox(height: Brand.spaceSm),
              Wrap(
                spacing: Brand.spaceSm,
                children: <Widget>[
                  if (live != null)
                    TextButton(
                      key: const ValueKey<String>('staff-card-revoke'),
                      onPressed: busy
                          ? null
                          : () => _revoke(context, ref, live!.cardUid),
                      child: const Text('Revoke'),
                    ),
                  if (staff.status == StaffStatus.active)
                    OutlinedButton(
                      key: const ValueKey<String>('staff-card-assign-open'),
                      onPressed: busy
                          ? null
                          : () => _assign(context, replacing: live != null),
                      child: Text(
                        live != null ? 'Replace card' : 'Assign card',
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: Brand.spaceSm),
            Text(
              'Tapping the card at a door reader clocks them in, and tapping '
              'again later clocks them out. It only works at the branches they '
              'work at.',
              style: muted,
            ),
            if (live != null &&
                staff.status == StaffStatus.inactive) ...<Widget>[
              const SizedBox(height: Brand.spaceXs),
              Text(
                'The card is still live, but this person is deactivated, so '
                'the readers will not let them in.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            if (staff.status != StaffStatus.active && canManage) ...<Widget>[
              const SizedBox(height: Brand.spaceXs),
              Text(
                'Activate this person before giving them a card.',
                style: muted,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _assign(BuildContext context, {required bool replacing}) async {
    final String? message = await showStaffCardSheet(
      context,
      staffId: staff.id,
      replacing: replacing,
    );
    if (message == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _revoke(
    BuildContext context,
    WidgetRef ref,
    String cardUid,
  ) async {
    final String? reason = await showReasonDialog(
      context,
      title: 'Revoke card $cardUid?',
      body:
          'The readers refuse it from the next tap. The card stays on this '
          "person's history with the reason you give.",
      fieldLabel: 'Reason',
      hint: 'Lost card',
      confirmLabel: 'Revoke card',
      destructive: true,
    );
    if (reason == null || !context.mounted) return;
    final StaffAdminOutcome outcome = await ref
        .read(staffAdminProvider.notifier)
        .revokeStaffCard(staffId: staff.id, reason: reason);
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

const Map<String, String> _shiftSourceLabels = <String, String>{
  'card': 'Card',
  'offline_card': 'Card (reader was offline)',
  'manual': 'Entered by hand',
};

/// The console's `hoursAndMinutes`.
String hoursAndMinutes(int totalMinutes) {
  final int hours = totalMinutes ~/ 60;
  final int minutes = totalMinutes % 60;
  if (hours == 0) return '$minutes min';
  return minutes == 0 ? '$hours h' : '$hours h $minutes min';
}

String _rangeText(DateTime on, DateTime to) => on == to
    ? 'on ${formatPlainDate(on)}'
    : 'from ${formatPlainDate(on)} to ${formatPlainDate(to)}';

/// The Attendance tab: the console's `AttendancePanel`. One row per shift; a
/// shift nobody clocked out of is shown as such, never as guessed hours.
class StaffAttendanceTab extends ConsumerWidget {
  const StaffAttendanceTab({
    required this.staff,
    required this.on,
    required this.to,
    required this.page,
    required this.branchIds,
    required this.showBranch,
    required this.onRange,
    required this.onPage,
    super.key,
  });

  final StaffMember staff;
  final DateTime on;
  final DateTime to;
  final int page;
  final List<String>? branchIds;
  final bool showBranch;
  final void Function(DateTime on, DateTime to) onRange;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final StaffAttendanceQuery query = (
      staffId: staff.id,
      on: on,
      to: to,
      branchIds: branchIds,
      page: page,
    );
    final AsyncValue<StaffShiftPage> shifts = ref.watch(
      staffShiftsProvider(query),
    );
    final StaffAttendanceSummary? summary = ref
        .watch(
          staffAttendanceSummaryProvider((staffId: staff.id, on: on, to: to)),
        )
        .value;

    final int days = summary?.daysInRange ?? 0;
    final int minutes = summary?.minutesInRange ?? 0;
    final int forgotten = summary?.forgottenShiftsInRange ?? 0;
    final String sentence =
        '${staff.fullName} worked $days ${days == 1 ? 'day' : 'days'}'
        '${minutes > 0 ? ', ${hoursAndMinutes(minutes)} in total' : ''} '
        '${_rangeText(on, to)}.'
        '${forgotten > 0 ? ' $forgotten ${forgotten == 1 ? 'shift has' : 'shifts have'} no clock-out, so ${forgotten == 1 ? 'its time is' : 'their time is'} not counted.' : ''}';

    return RefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(staffAttendanceSummaryProvider)
          ..invalidate(staffShiftsProvider(query));
        await ref.read(staffShiftsProvider(query).future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Brand.spaceMd),
        children: <Widget>[
          OutlinedButton.icon(
            key: const ValueKey<String>('staff-attendance-range'),
            icon: const Icon(Icons.date_range_outlined),
            label: Text('${formatPlainDate(on)} – ${formatPlainDate(to)}'),
            onPressed: () => _pickRange(context),
          ),
          const SizedBox(height: Brand.spaceSm),
          Text(
            sentence,
            key: const ValueKey<String>('staff-attendance-sentence'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Brand.spaceSm),
          AsyncValueView<StaffShiftPage>(
            skeleton: const SkeletonRows(count: 3, horizontalPadding: 0),
            value: shifts,
            onRetry: () => ref.invalidate(staffShiftsProvider(query)),
            isEmpty: (StaffShiftPage p) => p.rows.isEmpty,
            emptyMessage: 'No clock-ins ${_rangeText(on, to)}.',
            data: (StaffShiftPage p) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final StaffShift shift in p.rows)
                  _ShiftTile(shift: shift, showBranch: showBranch),
                if (p.rows.any((StaffShift r) => r.autoClosed))
                  Padding(
                    padding: const EdgeInsets.only(top: Brand.spaceSm),
                    child: Text(
                      '"No clock-out recorded" means they clocked in and never '
                      'tapped out. After 16 hours the next tap starts a new '
                      'shift and closes the old one without an end time, '
                      'because the real time is not known.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (p.pageCount > 1)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      TextButton(
                        onPressed: p.page > 1 ? () => onPage(p.page - 1) : null,
                        child: const Text('← Newer'),
                      ),
                      Text('Page ${p.page} of ${p.pageCount}'),
                      TextButton(
                        onPressed: p.page < p.pageCount
                            ? () => onPage(p.page + 1)
                            : null,
                        child: const Text('Older →'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickRange(BuildContext context) async {
    final DateTime today = todayInOrgTimezone();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.utc(2020),
      lastDate: today,
      initialDateRange: DateTimeRange(start: on, end: to),
    );
    if (picked == null) return;
    onRange(
      DateTime.utc(picked.start.year, picked.start.month, picked.start.day),
      DateTime.utc(picked.end.year, picked.end.month, picked.end.day),
    );
  }
}

class _ShiftTile extends StatelessWidget {
  const _ShiftTile({required this.shift, required this.showBranch});

  final StaffShift shift;
  final bool showBranch;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int? worked = shift.workedMinutes;
    final String out = shift.clockedOutAt != null
        ? formatTime(shift.clockedOutAt!)
        : shift.isOpen
        ? 'On shift'
        : 'No clock-out recorded';
    return ListTile(
      key: ValueKey<String>('staff-shift-${shift.id}'),
      contentPadding: EdgeInsets.zero,
      title: Text(
        '${formatPlainDate(shift.attendedOn)} · '
        '${formatTime(shift.clockedInAt)} – $out',
        // The console colours a forgotten clock-out amber.
        style: shift.clockedOutAt == null && !shift.isOpen
            ? TextStyle(color: theme.colorScheme.error)
            : null,
      ),
      subtitle: Text(
        <String>[
          worked == null ? '--' : hoursAndMinutes(worked),
          if (showBranch) shift.branchName,
          shift.deviceName ?? '--',
          _shiftSourceLabels[shift.inSource] ?? shift.inSource,
        ].join(' · '),
      ),
    );
  }
}
