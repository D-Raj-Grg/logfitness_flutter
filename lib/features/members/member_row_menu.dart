// The three dots on a member row: what the desk does to a member without
// reading their record first. The console's `member-row-actions.tsx`, with the
// actions this app has, plus Call.
//
// UX only, like every gate in the app: the database refuses independently, and
// each refusal below reaches the screen (CLAUDE.md).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/attendance/check_in_controller.dart';
import 'package:logfitness_flutter/features/attendance/check_in_screen.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/reason_dialog.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/members/member_edit_screen.dart';
import 'package:logfitness_flutter/features/members/member_list_controller.dart';
import 'package:logfitness_flutter/features/notifications/member_message_sheet.dart';
import 'package:logfitness_flutter/features/payments/record_payment_screen.dart';
import 'package:logfitness_flutter/features/payments/renew_membership_screen.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_dial.dart';

/// Opens a member's record, and re-reads their row on the way back.
Future<void> openMemberProfile(
  BuildContext context,
  String memberId, {
  int initialTab = 0,
}) => _pushThenRefresh(
  context,
  memberId,
  MemberDetailScreen(memberId: memberId, initialTab: initialTab),
);

Future<void> _pushThenRefresh(
  BuildContext context,
  String memberId,
  Widget screen,
) async {
  final ProviderContainer container = ProviderScope.containerOf(context);
  await Navigator.of(
    context,
  ).push<void>(MaterialPageRoute<void>(builder: (_) => screen));
  container.invalidate(memberStatusCountsProvider);
  await container.read(memberListProvider.notifier).refreshRow(memberId);
}

class MemberRowMenu extends ConsumerWidget {
  const MemberRowMenu({required this.member, super.key});

  final MemberOverview member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<VoidCallback>(
      key: ValueKey<String>('member-menu-${member.id}'),
      tooltip: 'Actions for ${member.fullName}',
      padding: EdgeInsets.zero,
      icon: const Icon(Icons.more_vert),
      style: IconButton.styleFrom(minimumSize: const Size(44, 48)),
      onSelected: (VoidCallback run) => run(),
      itemBuilder: (BuildContext _) => _entries(context, ref),
    );
  }

  List<PopupMenuEntry<VoidCallback>> _entries(
    BuildContext context,
    WidgetRef ref,
  ) {
    final Set<StaffCapability> capabilities = ref.read(
      staffCapabilitiesProvider,
    );
    bool can(StaffCapability capability) => capabilities.contains(capability);
    final Set<String>? branches = ref.read(writableBranchIdsProvider);
    final bool canFreeze =
        can(StaffCapability.freezeMembership) &&
        (branches == null || branches.contains(member.homeBranchId));
    // An archived member is off the floor: nothing to sell, take, freeze,
    // check in or text until someone restores them.
    final bool working = !member.isArchived;
    final String id = member.id;

    PopupMenuItem<VoidCallback> item(
      String key,
      IconData icon,
      String label,
      VoidCallback run,
    ) => PopupMenuItem<VoidCallback>(
      key: ValueKey<String>('member-menu-$key'),
      value: run,
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20),
          const SizedBox(width: Brand.spaceMd),
          Flexible(child: Text(label)),
        ],
      ),
    );

    final List<List<PopupMenuEntry<VoidCallback>>>
    groups = <List<PopupMenuEntry<VoidCallback>>>[
      <PopupMenuEntry<VoidCallback>>[
        item(
          'view',
          Icons.person_outline,
          'View profile',
          () => openMemberProfile(context, id),
        ),
        if (can(StaffCapability.editMembers))
          item(
            'edit',
            Icons.edit_outlined,
            'Edit details',
            () => _edit(context),
          ),
      ],
      <PopupMenuEntry<VoidCallback>>[
        if (working &&
            member.status != MemberStatus.left &&
            can(StaffCapability.renewMembership))
          item(
            'renew',
            Icons.autorenew,
            member.hasMembershipHistory ? 'Renew' : 'Sell a plan',
            () => _pushThenRefresh(
              context,
              id,
              RenewMembershipScreen(memberId: id, memberName: member.fullName),
            ),
          ),
        if (working && member.hasDues && can(StaffCapability.collectPayment))
          item(
            'pay',
            Icons.payments_outlined,
            'Record payment',
            () => _pushThenRefresh(
              context,
              id,
              RecordPaymentScreen(memberId: id, memberName: member.fullName),
            ),
          ),
        if (working && can(StaffCapability.checkIn))
          item(
            'check-in',
            Icons.how_to_reg_outlined,
            'Check in',
            () => _checkIn(Navigator.of(context).context),
          ),
        // Freezing needs the membership and its freeze history, which the
        // profile reads: these open it on its Actions tab.
        if (working &&
            canFreeze &&
            member.membershipStatus == MembershipStatus.active &&
            (member.freezeAvailable ?? 0) > 0)
          item(
            'freeze',
            Icons.pause_circle_outline,
            'Freeze membership',
            () => openMemberProfile(context, id, initialTab: kMemberActionsTab),
          ),
        if (working &&
            canFreeze &&
            member.membershipStatus == MembershipStatus.frozen)
          item(
            'unfreeze',
            Icons.play_circle_outline,
            'Unfreeze membership',
            () => openMemberProfile(context, id, initialTab: kMemberActionsTab),
          ),
      ],
      <PopupMenuEntry<VoidCallback>>[
        if (working && can(StaffCapability.sendMemberMessage))
          item(
            'message',
            Icons.sms_outlined,
            'Send SMS',
            () => showMemberMessageSheet(
              context,
              memberId: id,
              fullName: member.fullName,
            ),
          ),
        if (member.phone.isNotEmpty)
          item(
            'call',
            Icons.call_outlined,
            'Call',
            () => dialPhone(context, member.phone),
          ),
      ],
    ];

    return <PopupMenuEntry<VoidCallback>>[
      for (final (int i, List<PopupMenuEntry<VoidCallback>> group)
          in groups
              .where((g) => g.isNotEmpty)
              .indexed) ...<PopupMenuEntry<VoidCallback>>[
        if (i > 0) const PopupMenuDivider(),
        ...group,
      ],
    ];
  }

  Future<void> _edit(BuildContext context) async {
    final ProviderContainer container = ProviderScope.containerOf(context);
    final NavigatorState navigator = Navigator.of(context);
    Member? record;
    AppFailure? failure;
    try {
      record = await container
          .read(membersRepositoryProvider)
          .fetchById(member.id);
    } catch (error, stackTrace) {
      failure = mapError(error, stackTrace);
    }
    if (!navigator.mounted) return;
    if (record == null) {
      showFailureSnackBar(
        navigator.context,
        failure ??
            const AppFailure(
              FailureKind.notFound,
              'That member is not available to this account.',
            ),
      );
      return;
    }
    final Member found = record;
    await navigator.push<bool>(
      MaterialPageRoute<bool>(builder: (_) => MemberEditScreen(member: found)),
    );
    await container.read(memberListProvider.notifier).refreshRow(member.id);
  }

  /// [context] is the navigator's, which outlives the row.
  Future<void> _checkIn(BuildContext context, {String? overrideReason}) async {
    final ProviderContainer container = ProviderScope.containerOf(context);
    // The branch the desk is standing in, else the member's home branch.
    final CheckInOutcome outcome = await container
        .read(checkInControllerProvider.notifier)
        .checkIn(
          memberId: member.id,
          branchId:
              container.read(branchScopeProvider).selectedBranchId ??
              member.homeBranchId,
          overrideReason: overrideReason,
        );
    if (!context.mounted) return;

    switch (outcome) {
      case CheckInRecorded(:final result):
        // The same card the check-in screen shows: dues and expiry are worth
        // saying while the person is standing there.
        await showModalBottomSheet<void>(
          context: context,
          useSafeArea: true,
          showDragHandle: true,
          builder: (BuildContext sheet) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Brand.spaceMd,
              0,
              Brand.spaceMd,
              Brand.spaceLg,
            ),
            child: CheckInOutcomeCard(
              result: result,
              onDismiss: () => Navigator.of(sheet).pop(),
            ),
          ),
        );
        await container.read(memberListProvider.notifier).refreshRow(member.id);
      case CheckInDuplicate():
        final String? reason = await showReasonDialog(
          context,
          title: 'Already checked in today',
          body:
              '${member.fullName} has already been checked in today. Record a '
              'second visit?',
          fieldLabel: 'Reason',
          hint: 'Recorded against the visit',
          confirmLabel: 'Check in again',
        );
        if (reason != null && context.mounted) {
          await _checkIn(context, overrideReason: reason);
        }
      case CheckInFailed(:final failure):
        showFailureSnackBar(context, failure);
    }
  }
}
