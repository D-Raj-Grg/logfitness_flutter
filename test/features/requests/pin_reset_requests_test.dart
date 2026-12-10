// Forgot-PIN requests (Task 4.3): the PIN resets tab of the Requests
// destination, its three answers, and the combined badge.
//
// The refusals are the point: the database says why a PIN cannot be texted
// ("no mobile number", "SMS is not set up"), and that sentence must reach the
// desk as written, inside the dialog, with the request still listed (Review
// Focus 2).
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/member_pin.dart';
import 'package:logfitness_flutter/data/members/member_pin_repository.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_request.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_requests_repository.dart';
import 'package:logfitness_flutter/data/requests/renewal_request.dart';
import 'package:logfitness_flutter/data/requests/renewal_requests_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/requests/requests_screen.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

PendingPinResetRequest _row({String id = 'p-1', String phone = '9800000000'}) =>
    PendingPinResetRequest(
      request: PinResetRequest(
        id: id,
        orgId: 'org-1',
        memberId: 'm-$id',
        status: PinResetRequestStatus.pending,
        requestCount: 2,
        requestedAt: DateTime.utc(2026, 12, 9),
        lastRequestedAt: DateTime.now().toUtc().subtract(
          const Duration(minutes: 5),
        ),
      ),
      member: PinResetRequestMember(
        id: 'm-$id',
        fullName: 'Hari Thapa',
        memberCode: 'M00094',
        phone: phone,
        homeBranchId: 'branch-1',
        cardNo: 12,
      ),
    );

class _FakePinResets implements PinResetRequestsRepository {
  _FakePinResets(this.rows);

  List<PendingPinResetRequest> rows;
  Object? smsError;
  Completer<void>? smsGate;
  Object? dismissError;
  Object? countError;
  int listCalls = 0;
  final List<String> dismissed = <String>[];
  final List<String> texted = <String>[];

  @override
  Future<List<PendingPinResetRequest>> listPendingPinResetRequests({
    List<String>? branchIds,
  }) async {
    listCalls++;
    return rows;
  }

  @override
  Future<int> countPendingPinResetRequests({List<String>? branchIds}) async {
    if (countError != null) throw countError!;
    return rows.length;
  }

  @override
  Future<void> dismissPinResetRequest(String requestId) async {
    if (dismissError != null) throw dismissError!;
    dismissed.add(requestId);
    rows = rows.where((r) => r.request.id != requestId).toList();
  }

  @override
  Future<String> sendMemberPinSms(String memberId) async {
    await smsGate?.future;
    if (smsError != null) throw smsError!;
    texted.add(memberId);
    return '98000xxxxx';
  }
}

class _FakeRenewals implements RenewalRequestsRepository {
  int count = 0;

  @override
  Future<List<PendingRenewalRequest>> listPendingRenewalRequests({
    List<String>? branchIds,
  }) async => const <PendingRenewalRequest>[];

  @override
  Future<int> countPendingRenewalRequests({List<String>? branchIds}) async =>
      count;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakePins implements MemberPinRepository {
  @override
  Future<MemberPinStatus> getMemberPinStatus(String memberId) async =>
      const MemberPinStatus();

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

List<dynamic> _overrides(_FakePinResets resets, {_FakeRenewals? renewals}) => [
  pinResetRequestsRepositoryProvider.overrideWithValue(resets),
  renewalRequestsRepositoryProvider.overrideWithValue(
    renewals ?? _FakeRenewals(),
  ),
  memberPinRepositoryProvider.overrideWithValue(_FakePins()),
  staffRoleProvider.overrideWithValue(StaffRole.frontDesk),
  branchScopeProvider.overrideWithValue(
    const BranchScope(
      options: <String>['branch-1'],
      selectedBranchId: null,
      isOrgWide: false,
    ),
  ),
  requestsPollIntervalProvider.overrideWithValue(const Duration(hours: 1)),
];

Future<void> _pumpPinTab(WidgetTester tester, _FakePinResets resets) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [..._overrides(resets)],
      child: const MaterialApp(home: RequestsScreen()),
    ),
  );
  ProviderScope.containerOf(
    tester.element(find.byType(RequestsScreen)),
  ).read(activeStaffDestinationProvider.notifier).select(requestsDestinationId);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey<String>('requests-tab-pins')));
  await tester.pumpAndSettle();
}

Future<void> _textIt(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey<String>('pin-reset-sms-p-1')));
  await tester.pumpAndSettle();
  expect(find.text('Send Hari Thapa a new PIN?'), findsOneWidget);
  await tester.tap(find.byKey(const ValueKey<String>('pin-reset-sms-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the SMS dialog stays until the answer lands', (tester) async {
    final _FakePinResets resets = _FakePinResets(<PendingPinResetRequest>[
      _row(),
    ])..smsGate = Completer<void>();
    await _pumpPinTab(tester, resets);
    await tester.tap(find.byKey(const ValueKey<String>('pin-reset-sms-p-1')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('pin-reset-sms-confirm')),
    );
    await tester.pump();

    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Send Hari Thapa a new PIN?'), findsOneWidget);

    resets.smsGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Send Hari Thapa a new PIN?'), findsNothing);
    expect(resets.texted, hasLength(1));
  });

  testWidgets('a row says who, which card, which phone, and how often', (
    tester,
  ) async {
    await _pumpPinTab(tester, _FakePinResets(<PendingPinResetRequest>[_row()]));

    expect(find.text('PIN resets (1)'), findsOneWidget);
    expect(find.text('Hari Thapa'), findsOneWidget);
    expect(find.text('M00094  NO. 0012'), findsOneWidget);
    expect(find.text('9800000000'), findsOneWidget);
    expect(find.text('asked 2× · last 5 min ago'), findsOneWidget);
    expect(find.text('Send new PIN by SMS'), findsOneWidget);
    expect(find.text('Hand over at desk'), findsOneWidget);
    expect(find.text('Dismiss'), findsOneWidget);
  });

  testWidgets('no phone on the record: Send is off, and says why', (
    tester,
  ) async {
    await _pumpPinTab(
      tester,
      _FakePinResets(<PendingPinResetRequest>[_row(phone: '')]),
    );

    expect(find.text('No phone'), findsOneWidget);
    final send = find.byKey(const ValueKey<String>('pin-reset-sms-p-1'));
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    expect(
      find.byWidgetPredicate(
        (w) => w is Tooltip && w.message == 'No phone on the record',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a text closes the dialog and says where it went', (
    tester,
  ) async {
    final resets = _FakePinResets(<PendingPinResetRequest>[_row()]);
    await _pumpPinTab(tester, resets);

    await _textIt(tester);

    expect(resets.texted, <String>['m-p-1']);
    expect(
      find.text(
        'New PIN queued by SMS to 98000xxxxx. If it does not arrive, the '
        'request comes back here.',
      ),
      findsOneWidget,
    );
  });

  for (final String sentence in <String>[
    'This member has no mobile number to text. Give them a PIN at the desk '
        'instead.',
    'SMS is not set up for this gym, so a PIN cannot be texted. Give it at '
        'the desk instead.',
  ]) {
    testWidgets('"${sentence.substring(0, 24)}…" is shown in the dialog', (
      tester,
    ) async {
      final resets = _FakePinResets(<PendingPinResetRequest>[_row()])
        ..smsError = PostgrestException(message: sentence, code: '23514');
      await _pumpPinTab(tester, resets);

      await _textIt(tester);

      expect(find.text(sentence), findsOneWidget);
      // Still open, and the request still waiting.
      expect(find.text('Send Hari Thapa a new PIN?'), findsOneWidget);
      expect(resets.rows, hasLength(1));
    });
  }

  testWidgets('a dismissed request leaves the list after the refresh', (
    tester,
  ) async {
    final resets = _FakePinResets(<PendingPinResetRequest>[_row()]);
    await _pumpPinTab(tester, resets);
    final int before = resets.listCalls;

    await tester.tap(
      find.byKey(const ValueKey<String>('pin-reset-dismiss-p-1')),
    );
    await tester.pumpAndSettle();

    expect(resets.dismissed, <String>['p-1']);
    expect(resets.listCalls, greaterThan(before));
    expect(find.text('Request dismissed.'), findsOneWidget);
    expect(find.text('Hari Thapa'), findsNothing);
    expect(find.text('No PIN requests.'), findsOneWidget);
  });

  testWidgets('Review Focus 2: a refused dismiss keeps its row', (
    tester,
  ) async {
    final resets = _FakePinResets(<PendingPinResetRequest>[_row()])
      ..dismissError = const PostgrestException(
        message: 'Only front desk, managers and owners can manage member PINs',
        code: '42501',
      );
    await _pumpPinTab(tester, resets);

    await tester.tap(
      find.byKey(const ValueKey<String>('pin-reset-dismiss-p-1')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Only front desk, managers and owners can manage member PINs'),
      findsOneWidget,
    );
    expect(find.text('Hari Thapa'), findsOneWidget);
  });

  testWidgets('Hand over at desk opens the member PIN sheet', (tester) async {
    await _pumpPinTab(tester, _FakePinResets(<PendingPinResetRequest>[_row()]));

    await tester.tap(find.byKey(const ValueKey<String>('pin-reset-desk-p-1')));
    await tester.pumpAndSettle();

    expect(find.text('Member app PIN'), findsOneWidget);
    expect(find.text('Generate new PIN'), findsOneWidget);
  });

  group('the badge', () {
    test('is renewals plus PIN resets', () async {
      final container = ProviderContainer(
        overrides: [
          ..._overrides(
            _FakePinResets(<PendingPinResetRequest>[_row(), _row(id: 'p-2')]),
            renewals: _FakeRenewals()..count = 3,
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(requestsBadgeCountProvider, (_, _) {});

      expect(await container.read(requestsBadgeCountProvider.future), 5);
    });

    test('a failed PIN count does not hide the renewals', () async {
      final container = ProviderContainer(
        overrides: [
          ..._overrides(
            _FakePinResets(<PendingPinResetRequest>[])
              ..countError = Exception('offline'),
            renewals: _FakeRenewals()..count = 3,
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(requestsBadgeCountProvider, (_, _) {});

      expect(await container.read(requestsBadgeCountProvider.future), 3);
    });
  });
}
