// Renewal requests (Task 4.1): the Requests destination's list, the desk's
// two answers, the 45 s poll and its gates, and the member profile's panel.
//
// The load-bearing cases are the refusals (Review Focus 2): a request the
// database will not close -- another branch's member, or one somebody else
// already closed -- must show the database's own sentence and leave the row
// where it was, never drop it optimistically.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_request.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_requests_repository.dart';
import 'package:logfitness_flutter/data/requests/renewal_request.dart';
import 'package:logfitness_flutter/data/requests/renewal_requests_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/common/reason_dialog.dart';
import 'package:logfitness_flutter/features/requests/member_renewal_requests_panel.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/requests/requests_screen.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

RenewalRequest _request({
  String id = 'r-1',
  String memberId = 'm-1',
  String? phone = '9811111111',
  String? note = 'Call after 5',
  RenewalRequestStatus status = RenewalRequestStatus.pending,
  int count = 3,
  String? handledNote,
}) => RenewalRequest(
  id: id,
  orgId: 'org-1',
  memberId: memberId,
  phone: phone,
  note: note,
  status: status,
  requestCount: count,
  requestedAt: DateTime.utc(2026, 12, 1),
  lastRequestedAt: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
  handledAt: status == RenewalRequestStatus.pending
      ? null
      : DateTime.utc(2026, 12, 2),
  handledNote: handledNote,
);

const RenewalRequestMember _member = RenewalRequestMember(
  id: 'm-1',
  fullName: 'Sita Rai',
  memberCode: 'M00042',
  phone: '9800000000',
  currentPlanName: 'Monthly',
  daysToExpiry: -3,
  homeBranchId: 'branch-1',
  cardNo: 4,
);

class _FakeRepository implements RenewalRequestsRepository {
  _FakeRepository({List<PendingRenewalRequest>? rows, this.handleError})
    : rows =
          rows ??
          <PendingRenewalRequest>[
            PendingRenewalRequest(request: _request(), member: _member),
          ];

  List<PendingRenewalRequest> rows;
  List<RenewalRequest> memberRows = <RenewalRequest>[];
  Object? handleError;
  Object? countError;
  int listCalls = 0;
  final List<(String, RenewalRequestStatus, String?)> handled =
      <(String, RenewalRequestStatus, String?)>[];

  @override
  Future<List<PendingRenewalRequest>> listPendingRenewalRequests({
    List<String>? branchIds,
  }) async {
    listCalls++;
    return rows;
  }

  @override
  Future<int> countPendingRenewalRequests({List<String>? branchIds}) async {
    if (countError != null) throw countError!;
    return rows.length;
  }

  @override
  Future<List<RenewalRequest>> listRenewalRequestsForMember(
    String memberId,
  ) async => memberRows;

  @override
  Future<RenewalRequest> handleRenewalRequest(
    String id,
    RenewalRequestStatus status, {
    String? note,
  }) async {
    if (handleError != null) throw handleError!;
    handled.add((id, status, note));
    rows = rows.where((r) => r.request.id != id).toList();
    return _request(id: id, status: status);
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// Nobody waiting for a PIN: the screen reads both lists, and these tests are
/// about the renewals.
class _NoPinResets implements PinResetRequestsRepository {
  @override
  Future<List<PendingPinResetRequest>> listPendingPinResetRequests({
    List<String>? branchIds,
  }) async => const <PendingPinResetRequest>[];

  @override
  Future<int> countPendingPinResetRequests({List<String>? branchIds}) async =>
      0;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

List<dynamic> _overrides(
  _FakeRepository repository, {
  Duration poll = const Duration(hours: 1),
}) => [
  renewalRequestsRepositoryProvider.overrideWithValue(repository),
  pinResetRequestsRepositoryProvider.overrideWithValue(_NoPinResets()),
  staffRoleProvider.overrideWithValue(StaffRole.frontDesk),
  branchScopeProvider.overrideWithValue(
    const BranchScope(
      options: <String>['branch-1'],
      selectedBranchId: null,
      isOrgWide: false,
    ),
  ),
  requestsPollIntervalProvider.overrideWithValue(poll),
];

Future<ProviderContainer> _pumpScreen(
  WidgetTester tester,
  _FakeRepository repository, {
  bool onScreen = true,
  Duration poll = const Duration(hours: 1),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [..._overrides(repository, poll: poll)],
      child: const MaterialApp(home: RequestsScreen()),
    ),
  );
  final ProviderContainer container = ProviderScope.containerOf(
    tester.element(find.byType(RequestsScreen)),
  );
  if (onScreen) {
    container
        .read(activeStaffDestinationProvider.notifier)
        .select(requestsDestinationId);
  }
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('the list', () {
    testWidgets('a row says who, what they typed, how often, and the plan', (
      tester,
    ) async {
      await _pumpScreen(tester, _FakeRepository());

      expect(find.text('Sita Rai'), findsOneWidget);
      expect(find.text('M00042  NO. 0004'), findsOneWidget);
      expect(find.text('9800000000'), findsOneWidget);
      expect(find.text('Typed on the page: 9811111111'), findsOneWidget);
      expect(find.text('Call after 5'), findsOneWidget);
      expect(find.text('asked 3× · last 2 hours ago'), findsOneWidget);
      expect(find.textContaining('expired 3 days ago'), findsOneWidget);
      expect(find.text('Renew'), findsOneWidget);
      expect(find.text('Mark done'), findsOneWidget);
      expect(find.text('Reject'), findsOneWidget);
    });

    testWidgets('the typed phone is not repeated when it is the record', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        _FakeRepository(
          rows: <PendingRenewalRequest>[
            PendingRenewalRequest(
              request: _request(phone: '+977 9800000000'),
              member: _member.copyWith(phone: '+9779800000000'),
            ),
          ],
        ),
      );

      expect(find.textContaining('Typed on the page'), findsNothing);
    });

    testWidgets('nobody waiting says so', (tester) async {
      await _pumpScreen(
        tester,
        _FakeRepository(rows: <PendingRenewalRequest>[]),
      );

      expect(find.textContaining('No one is waiting.'), findsOneWidget);
    });

    testWidgets('an unreadable member is still listed', (tester) async {
      await _pumpScreen(
        tester,
        _FakeRepository(
          rows: <PendingRenewalRequest>[
            PendingRenewalRequest(request: _request()),
          ],
        ),
      );

      expect(find.text('Member not readable'), findsOneWidget);
      expect(find.text('No plan'), findsOneWidget);
    });
  });

  group('answers', () {
    testWidgets('Mark done closes it and re-reads the list', (tester) async {
      final repository = _FakeRepository();
      await _pumpScreen(tester, repository);
      final int before = repository.listCalls;

      await tester.tap(find.text('Mark done'));
      await tester.pumpAndSettle();

      expect(repository.handled, <(String, RenewalRequestStatus, String?)>[
        ('r-1', RenewalRequestStatus.done, null),
      ]);
      expect(find.text('Marked done.'), findsOneWidget);
      expect(repository.listCalls, greaterThan(before));
      expect(find.text('Sita Rai'), findsNothing);
    });

    testWidgets('Reject asks for an optional note the member never sees', (
      tester,
    ) async {
      final repository = _FakeRepository();
      await _pumpScreen(tester, repository);

      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();

      expect(find.text("Reject Sita Rai's request?"), findsOneWidget);
      expect(find.text('Note (optional)'), findsOneWidget);
      await tester.enterText(
        find.byKey(confirmReasonFieldKey),
        'Could not reach them',
      );
      await tester.tap(find.byKey(confirmSubmitKey));
      await tester.pumpAndSettle();

      expect(repository.handled, <(String, RenewalRequestStatus, String?)>[
        ('r-1', RenewalRequestStatus.rejected, 'Could not reach them'),
      ]);
      expect(find.text('Request rejected.'), findsOneWidget);
    });

    testWidgets('a request already closed says so verbatim and stays put', (
      tester,
    ) async {
      final repository = _FakeRepository(
        handleError: const PostgrestException(
          message: 'This request was already done',
          code: '23514',
        ),
      );
      await _pumpScreen(tester, repository);

      await tester.tap(find.text('Mark done'));
      await tester.pumpAndSettle();

      expect(find.text('This request was already done'), findsOneWidget);
      expect(find.text('Sita Rai'), findsOneWidget);
    });

    testWidgets('Review Focus 2: a refusal keeps its sentence and the row', (
      tester,
    ) async {
      // A branch-scoped desk acting on another branch's member.
      final repository = _FakeRepository(
        handleError: const PostgrestException(
          message:
              'Only front desk, managers and owners can handle renewal '
              'requests',
          code: '42501',
        ),
      );
      await _pumpScreen(tester, repository);
      final int before = repository.listCalls;

      await tester.tap(find.text('Mark done'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Only front desk, managers and owners can handle renewal requests',
        ),
        findsOneWidget,
      );
      expect(find.text('Sita Rai'), findsOneWidget);
      // Not re-read, and not dropped: the list is what the database said.
      expect(repository.listCalls, before);
    });
  });

  group('the poll', () {
    testWidgets('re-reads on its interval while on screen', (tester) async {
      final repository = _FakeRepository();
      await _pumpScreen(tester, repository, poll: const Duration(seconds: 1));
      final int before = repository.listCalls;

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(repository.listCalls, before + 2);
    });

    testWidgets('stops when another destination is on screen', (tester) async {
      final repository = _FakeRepository();
      final container = await _pumpScreen(
        tester,
        repository,
        poll: const Duration(seconds: 1),
      );
      container.read(activeStaffDestinationProvider.notifier).select('members');
      await tester.pump();
      final int before = repository.listCalls;

      await tester.pump(const Duration(seconds: 5));

      expect(repository.listCalls, before);
      final state = tester.state<State<RequestsScreen>>(
        find.byType(RequestsScreen),
      );
      expect((state as dynamic).isPolling, isFalse);
    });

    testWidgets('stops in the background, reads at once on return', (
      tester,
    ) async {
      final repository = _FakeRepository();
      await _pumpScreen(tester, repository, poll: const Duration(seconds: 1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      final int before = repository.listCalls;
      await tester.pump(const Duration(seconds: 5));
      expect(repository.listCalls, before);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      expect(repository.listCalls, before + 1);
    });

    testWidgets('the timer is cancelled on dispose', (tester) async {
      final repository = _FakeRepository();
      await _pumpScreen(tester, repository, poll: const Duration(seconds: 1));

      await tester.pumpWidget(const SizedBox.shrink());
      final int before = repository.listCalls;
      await tester.pump(const Duration(seconds: 5));

      // A leaked periodic timer would both read again and fail this test
      // with "A Timer is still pending".
      expect(repository.listCalls, before);
    });
  });

  group('the badge', () {
    test('counts what is waiting', () async {
      final container = ProviderContainer(
        overrides: [..._overrides(_FakeRepository())],
      );
      addTearDown(container.dispose);
      container.listen(requestsBadgeCountProvider, (_, _) {});

      expect(await container.read(requestsBadgeCountProvider.future), 1);
    });

    test('a failed count is no badge, not an error', () async {
      final repository = _FakeRepository()..countError = Exception('offline');
      final container = ProviderContainer(
        overrides: [..._overrides(repository)],
      );
      addTearDown(container.dispose);
      container.listen(requestsBadgeCountProvider, (_, _) {});

      expect(await container.read(requestsBadgeCountProvider.future), 0);
    });
  });

  group('the profile panel', () {
    Future<void> pumpPanel(WidgetTester tester, _FakeRepository repository) =>
        tester
            .pumpWidget(
              ProviderScope(
                overrides: [..._overrides(repository)],
                child: const MaterialApp(
                  home: Scaffold(
                    body: SingleChildScrollView(
                      child: MemberRenewalRequestsPanel(
                        memberId: 'm-1',
                        fullName: 'Sita Rai',
                      ),
                    ),
                  ),
                ),
              ),
            )
            .then((_) => tester.pumpAndSettle());

    testWidgets('a pending ask is a banner with the two answers', (
      tester,
    ) async {
      final repository = _FakeRepository()
        ..memberRows = <RenewalRequest>[
          _request(),
          _request(
            id: 'r-0',
            status: RenewalRequestStatus.rejected,
            handledNote: 'Moved away',
            count: 1,
          ),
        ];
      await pumpPanel(tester, repository);

      expect(find.text('Asked to renew from the balance page'), findsOneWidget);
      expect(
        find.text(
          '2 hours ago · asked 3× · phone 9811111111 · note Call after 5',
        ),
        findsOneWidget,
      );
      expect(find.text('Mark done'), findsOneWidget);
      expect(find.text('Past requests (1)'), findsOneWidget);

      await tester.tap(find.text('Past requests (1)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Rejected · Moved away'), findsOneWidget);
    });

    testWidgets('no history renders nothing', (tester) async {
      await pumpPanel(tester, _FakeRepository());

      expect(find.textContaining('balance page'), findsNothing);
      expect(find.textContaining('Past requests'), findsNothing);
    });
  });
}
