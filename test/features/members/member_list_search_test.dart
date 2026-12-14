// The member list's defaults, its live search and its row menu.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/member_list_query.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/members/member_list_screen.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

MemberOverview _member(String name, {int duePaisa = 0}) => MemberOverview(
  id: name,
  orgId: 'org-1',
  homeBranchId: 'branch-1',
  homeBranchName: 'Thamel',
  memberCode: 'M-0001',
  fullName: name,
  phone: '9800000000',
  status: MemberStatus.active,
  joinedOn: DateTime.utc(2026, 1, 4),
  duePaisa: duePaisa,
  hasMembershipHistory: true,
);

class _Repository implements MembersRepository {
  final List<String> asked = <String>[];
  MemberSort? sort;
  Object? error;
  int duePaisa = 0;

  /// A term listed here is not answered until its completer is.
  final Map<String, Completer<void>> gates = <String, Completer<void>>{};

  @override
  Future<MemberListResult> listMembers(
    MemberListQuery query, {
    List<String>? branchIds,
    MemberSort sort = MemberSort.name,
  }) async {
    asked.add(query.q);
    this.sort = sort;
    await gates[query.q]?.future;
    if (error != null) throw mapError(error!);
    final String name = query.q.isEmpty ? 'Everyone' : 'Match ${query.q}';
    return MemberListResult(
      rows: <MemberOverview>[_member(name, duePaisa: duePaisa)],
      total: 1,
      page: query.page,
      pageSize: query.pageSize,
    );
  }

  @override
  Future<MemberStatusCounts> memberStatusCounts({
    List<String>? branchIds,
  }) async => const MemberStatusCounts(
    active: 1,
    expiring: 0,
    expired: 0,
    frozen: 0,
    withDues: 0,
  );

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester,
  _Repository repository, {
  StaffRole role = StaffRole.frontDesk,
}) async {
  final AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: role,
    branchIds: const <String>['branch-1'],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        membersRepositoryProvider.overrideWithValue(repository),
        claimsProvider.overrideWithValue(claims),
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
      ],
      child: const MaterialApp(home: MemberListScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(
    find.byKey(const ValueKey<String>('member-search')),
    text,
  );
  await tester.pump();
}

const Duration _past = Duration(milliseconds: 350);

void main() {
  testWidgets('opens newest first, with no chip and no dot', (
    WidgetTester tester,
  ) async {
    final repository = _Repository();
    await _pump(tester, repository);

    expect(repository.sort, MemberSort.newest);
    expect(
      find.byKey(const ValueKey<String>('member-active-filter')),
      findsNothing,
    );
    expect(find.byType(Badge), findsNothing);
  });

  testWidgets('typing shows skeletons at once and asks once, after a pause', (
    WidgetTester tester,
  ) async {
    final repository = _Repository();
    await _pump(tester, repository);

    await _type(tester, 'si');
    expect(find.byKey(asyncLoadingKey), findsOneWidget);
    expect(find.text('Everyone'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    await _type(tester, 'sita');
    expect(repository.asked, <String>['']);

    await tester.pump(_past);
    await tester.pumpAndSettle();
    expect(repository.asked, <String>['', 'sita']);
    expect(find.text('Match sita'), findsOneWidget);
  });

  testWidgets('one letter does not search, but the search key does', (
    WidgetTester tester,
  ) async {
    final repository = _Repository();
    await _pump(tester, repository);

    await _type(tester, '4');
    await tester.pump(_past);
    expect(repository.asked, <String>['']);
    expect(find.text('Everyone'), findsOneWidget);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(repository.asked, <String>['', '4']);
  });

  testWidgets('clearing brings the list back without waiting', (
    WidgetTester tester,
  ) async {
    final repository = _Repository();
    await _pump(tester, repository);
    await _type(tester, 'sita');
    await tester.pump(_past);
    await tester.pumpAndSettle();

    // The re-read is held back: the rows still come back at once.
    repository.gates[''] = Completer<void>();
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Everyone'), findsOneWidget);
    repository.gates['']!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a late answer to an older term is ignored', (
    WidgetTester tester,
  ) async {
    final repository = _Repository();
    await _pump(tester, repository);

    repository.gates['ram'] = Completer<void>();
    await _type(tester, 'ram');
    await tester.pump(_past);
    await _type(tester, 'sita');
    await tester.pump(_past);
    await tester.pumpAndSettle();
    repository.gates['ram']!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Match sita'), findsOneWidget);
    expect(find.text('Match ram'), findsNothing);
  });

  testWidgets('a rate limit says so and can be retried', (
    WidgetTester tester,
  ) async {
    final repository = _Repository();
    await _pump(tester, repository);

    repository.error = const PostgrestException(message: '', code: '429');
    await _type(tester, 'sita');
    await tester.pump(_past);
    await tester.pumpAndSettle();
    expect(
      find.text('Too many requests. Try again in a moment.'),
      findsOneWidget,
    );

    repository.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Match sita'), findsOneWidget);
  });

  group('row menu', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(
        find.byKey(const ValueKey<String>('member-menu-Everyone')),
      );
      await tester.pumpAndSettle();
    }

    Finder item(String key) => find.byKey(ValueKey<String>('member-menu-$key'));

    testWidgets('offers a front desk what the profile does', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _Repository()..duePaisa = 5000);
      await open(tester);

      for (final String key in <String>[
        'view',
        'edit',
        'renew',
        'pay',
        'check-in',
        'message',
        'call',
      ]) {
        expect(item(key), findsOneWidget, reason: key);
      }
      expect(item('freeze'), findsNothing);
    });

    testWidgets('offers no money or messages to a trainer', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _Repository(), role: StaffRole.trainer);
      await open(tester);

      expect(item('view'), findsOneWidget);
      expect(item('renew'), findsNothing);
      expect(item('pay'), findsNothing);
      expect(item('message'), findsNothing);
    });
  });
}
