// The two things the desk adds -- a member and a walk-in -- and who is offered
// each. Shared by the top bar's "+" and the lists' own empty states, so the two
// cannot drift apart.
//
// UX only, like every gate in `staff_capabilities.dart`: RLS and
// `register_member` are what refuse.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/members/member_list_controller.dart';
import 'package:logfitness_flutter/features/members/register_member_screen.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/visitors/visitor_form_screen.dart';

/// The console's "Add member" (`members.edit`), for someone who can also see
/// the member list.
bool canAddMember(Set<StaffCapability> capabilities) =>
    capabilities.contains(StaffCapability.lookUpMember) &&
    capabilities.contains(StaffCapability.editMembers);

/// Whoever is offered the visitor log may add to it.
bool canAddVisitor(Set<StaffCapability> capabilities) =>
    capabilities.contains(StaffCapability.walkInSignup);

Future<void> openRegisterMember(BuildContext context) async {
  // Taken before the push: the caller may be gone by the time it returns, and
  // the list still has to hear about the new member.
  final ProviderContainer container = ProviderScope.containerOf(context);
  await Navigator.of(context).push<String>(
    MaterialPageRoute<String>(builder: (_) => const RegisterMemberScreen()),
  );
  // A registration that landed is a row the list does not have yet. The list
  // stays mounted behind the other destinations, so this reaches it from any.
  container
    ..invalidate(memberListProvider)
    ..invalidate(memberStatusCountsProvider);
}

/// Nothing to do afterwards: `VisitorActions` re-reads the log itself.
Future<void> openLogVisitor(BuildContext context) async {
  await Navigator.of(context).push<String>(
    MaterialPageRoute<String>(builder: (_) => const VisitorFormScreen()),
  );
}
