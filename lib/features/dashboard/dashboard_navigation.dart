// Where a tap on the dashboard goes. A screen with its own place in the shell
// is selected there; a record is pushed over it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/members/member_list_query.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/members/member_list_controller.dart';
import 'package:logfitness_flutter/features/payments/arrears_screen.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';

void openDestination(WidgetRef ref, String id) =>
    ref.read(activeStaffDestinationProvider.notifier).select(id);

void openMembers(WidgetRef ref, MemberListFilter filter) {
  ref.read(memberQueryProvider.notifier).setStatus(filter);
  openDestination(ref, 'members');
}

Future<void> openMember(BuildContext context, String memberId) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MemberDetailScreen(memberId: memberId),
      ),
    );

/// Pushed rather than selected: it is open to `payments.view`, which not
/// everyone with a Reports destination in the shell needs to hold.
Future<void> openArrears(BuildContext context) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Arrears')),
          body: const ArrearsScreen(),
        ),
      ),
    );
