// Opening a member from the Cards screen, and coming back to a true list.
//
// The desk follows a card to its holder to do what the Cards screen will not:
// revoke the card ("Card 0004 is in someone's hand; revoke it first"), replace
// it, edit who they are. None of that goes through the Cards controllers, and
// a pushed route does not change `activeStaffDestinationProvider`, so the
// screen's refresh-on-open never fires. Without this the desk comes back to a
// row that still says Assigned.
//
// Both tabs open a member the same way, so there is one way to do it. Reading
// the lists again on return is cheap (they are `autoDispose`, one page each)
// and is the only way to be right about changes made over there.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/cards/card_actions_controller.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// Pushes [memberId]'s profile and, when it is popped, reads both Cards lists
/// again.
Future<void> openMemberFromCards(
  BuildContext context,
  WidgetRef ref,
  String memberId,
) async {
  // The console's `canOpenMember` (`members.view`): a card role without the
  // member list does not follow a card to its holder.
  if (!ref
      .read(staffCapabilitiesProvider)
      .contains(StaffCapability.lookUpMember)) {
    return;
  }
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => MemberDetailScreen(memberId: memberId),
    ),
  );
  // The desk may have left Cards altogether while the profile was open.
  if (!context.mounted) {
    return;
  }
  ref.read(cardActionsProvider.notifier).refreshLists();
}
