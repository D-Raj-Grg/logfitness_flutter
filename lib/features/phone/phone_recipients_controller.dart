// Finding a member to message by name, for the New message sheet.
//
// The console's `searchPhoneRecipients` (`app/(app)/phone/actions.ts`): the
// same `searchMembersForCheckIn` the check-in box uses, six hits, and an empty
// answer rather than an error when the search fails -- a type-ahead that
// throws at a person mid-word is worse than one that shows nothing yet, and
// the number can always be typed. That is the only place a read failure is not
// shown, and it is this one.
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';

part 'phone_recipients_controller.g.dart';

/// How many members the type-ahead offers.
const int kPhoneRecipientLimit = 6;

/// Whether [text] reads as a number being typed rather than a name: digits,
/// `+`, spaces and hyphens only. A number is used as typed and never searched.
bool looksLikeNumber(String text) =>
    RegExp(r'^[+\d\s-]+$').hasMatch(text.trim());

@riverpod
Future<List<MemberOverview>> phoneRecipientSearch(Ref ref, String term) async {
  final String trimmed = term.trim();
  // The console's `recipientSearchSchema`: two to forty characters.
  if (trimmed.length < 2 || trimmed.length > 40 || looksLikeNumber(trimmed)) {
    return const <MemberOverview>[];
  }
  try {
    final List<MemberOverview> rows = await ref
        .watch(membersRepositoryProvider)
        .searchMembersForCheckIn(trimmed, limit: kPhoneRecipientLimit);
    return <MemberOverview>[
      for (final MemberOverview row in rows)
        if (row.fullName.isNotEmpty && row.phone.isNotEmpty) row,
    ];
  } catch (_) {
    return const <MemberOverview>[];
  }
}
