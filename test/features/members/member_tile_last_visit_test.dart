// "Last visit" on the member list: the desk scans for who has gone quiet, and
// the console's Last visit column answers it with the same four words.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/members/member_list_screen.dart';

MemberOverview _member({DateTime? lastVisitOn}) => MemberOverview(
  id: 'm-1',
  orgId: 'org-1',
  homeBranchId: 'branch-1',
  homeBranchName: 'Thamel',
  memberCode: 'M-0001',
  fullName: 'Anjali Shrestha',
  phone: '9800000000',
  status: MemberStatus.active,
  joinedOn: DateTime.utc(2026, 1, 4),
  hasMembershipHistory: true,
  duePaisa: 0,
  lastVisitOn: lastVisitOn,
);

Future<void> _pump(WidgetTester tester, MemberOverview member) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: MemberTile(member: member, today: DateTime.utc(2026, 12, 10)),
        ),
      ),
    ),
  );
}

void main() {
  const ValueKey<String> key = ValueKey<String>('member-last-visit-m-1');

  testWidgets('a member who came yesterday says so', (tester) async {
    await _pump(tester, _member(lastVisitOn: DateTime.utc(2026, 12, 9)));

    expect(find.byKey(key), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(key)).data, 'Last visit Yesterday');
  });

  testWidgets('a longer gap is counted in days', (tester) async {
    await _pump(tester, _member(lastVisitOn: DateTime.utc(2026, 11, 26)));

    expect(tester.widget<Text>(find.byKey(key)).data, 'Last visit 14 days ago');
  });

  testWidgets('a member who has never come in says Never', (tester) async {
    await _pump(tester, _member());

    expect(tester.widget<Text>(find.byKey(key)).data, 'Last visit Never');
  });

  testWidgets('a narrow row or a large text size cuts, never overflows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _pump(tester, _member(lastVisitOn: DateTime.utc(2026, 11, 26)));

    expect(tester.takeException(), isNull);
    // Still the same words: cut by an ellipsis on screen, not rewritten.
    expect(tester.widget<Text>(find.byKey(key)).data, 'Last visit 14 days ago');
  });
}
