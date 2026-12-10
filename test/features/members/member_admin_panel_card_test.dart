// What the member's Actions tab says about the card they hold: the number
// printed on it when it has one ("NO. 0004"), so the desk and the member are
// talking about the same plastic, and nothing invented when it has none.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/data/members/member_card.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/members/member_admin_panel.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

import '../cards/card_test_kit.dart';

final Member _member = Member(
  id: 'm-7',
  orgId: 'org-1',
  homeBranchId: 'branch-1',
  memberCode: 'M00007',
  fullName: 'Sita Rai',
  phone: '9800000007',
  status: MemberStatus.active,
  joinedOn: DateTime.utc(2026, 1, 4),
  createdAt: DateTime.utc(2026, 1, 4),
  updatedAt: DateTime.utc(2026, 1, 4),
);

final MemberCard _live = MemberCard(
  id: 'card-1',
  orgId: 'org-1',
  memberId: 'm-7',
  cardUid: '04A31B2C',
  assignedAt: DateTime.utc(2026, 11, 9),
);

Future<void> _pump(
  WidgetTester tester, {
  int? cardNo,
  bool holdsCard = true,
}) async {
  usePhone(tester);
  await tester.pumpWidget(
    cardsApp(
      memberCards: FakeMemberCardsRepository(
        live: holdsCard
            ? <String, MemberCard>{'m-7': _live}
            : const <String, MemberCard>{},
      ),
      capabilities: capabilitiesFor(StaffRole.frontDesk),
      child: SingleChildScrollView(
        child: MemberAdminPanel(member: _member, cardNo: cardNo),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a printed card shows its number before its chip', (
    tester,
  ) async {
    await _pump(tester, cardNo: 4);

    expect(
      find.text('NO. 0004 · Card 04A31B2C · since 09 Nov 2026'),
      findsOneWidget,
    );
  });

  testWidgets('an older chip with no number shows just the chip', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.textContaining('NO.'), findsNothing);
    expect(find.text('Card 04A31B2C · since 09 Nov 2026'), findsOneWidget);
  });

  testWidgets('no card at all says so, whatever number the overview had', (
    tester,
  ) async {
    await _pump(tester, cardNo: 4, holdsCard: false);

    expect(find.text('No card. Tap to assign one.'), findsOneWidget);
    expect(find.textContaining('NO. 0004'), findsNothing);
  });
}
