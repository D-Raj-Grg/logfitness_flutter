// The Freezes section of a member's profile: the numbers a desk is asked for
// ("how long has she been frozen in total?"), and the history behind them.
// Wording is the console's (`member-history-tabs.tsx`).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/memberships/membership.dart';
import 'package:logfitness_flutter/data/memberships/membership_freeze.dart';
import 'package:logfitness_flutter/data/memberships/memberships_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/members/member_freezes_tab.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The gym's today, handed to the tab so no assertion depends on the clock.
final DateTime _today = DateTime.utc(2026, 12, 5);

Membership _membership({
  String id = 'ms-1',
  MembershipStatus status = MembershipStatus.active,
  int frozenDays = 0,
  DateTime? frozenOn,
  DateTime? frozenUntil,
}) => Membership(
  id: id,
  orgId: 'org-1',
  branchId: 'branch-1',
  memberId: 'm-1',
  planId: 'plan-1',
  planName: 'Half-yearly',
  planType: PlanType.time,
  startDate: DateTime.utc(2026, 9, 1),
  endDate: DateTime.utc(2027, 3, 1),
  pricePaisa: 900000,
  discountPaisa: 0,
  signupFeePaisa: 0,
  status: status,
  frozenOn: frozenOn,
  frozenUntil: frozenUntil,
  frozenDays: frozenDays,
  freezeDays: 15,
  createdAt: DateTime.utc(2026, 9, 1),
  updatedAt: DateTime.utc(2026, 9, 1),
);

MembershipFreeze _freeze({
  String id = 'f-1',
  DateTime? frozenOn,
  DateTime? plannedUntil,
  DateTime? resumedOn,
  int? days,
  String? endedBy,
  String? notes,
  String? planName = 'Half-yearly',
}) => MembershipFreeze(
  id: id,
  membershipId: 'ms-1',
  frozenOn: frozenOn ?? DateTime.utc(2026, 11, 2),
  plannedUntil: plannedUntil,
  resumedOn: resumedOn,
  days: days,
  endedBy: endedBy,
  notes: notes,
  createdAt: DateTime.utc(2026, 11, 2),
  planName: planName,
);

class _FakeMembershipsRepository implements MembershipsRepository {
  _FakeMembershipsRepository({
    this.memberships = const <Membership>[],
    this.freezes = const <MembershipFreeze>[],
    this.error,
    this.membershipsError,
  });

  final List<Membership> memberships;
  final List<MembershipFreeze> freezes;
  final Object? error;

  /// A failing memberships read, with the freeze rows still readable: the
  /// total is computed from the memberships, so it must survive this.
  final Object? membershipsError;

  @override
  Future<List<Membership>> listMembershipsForMember(String memberId) async {
    if (membershipsError != null) {
      throw membershipsError!;
    }
    return memberships;
  }

  @override
  Future<List<MembershipFreeze>> listFreezesForMember(String memberId) async {
    if (error != null) {
      throw error!;
    }
    return freezes;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester,
  _FakeMembershipsRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [membershipsRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        home: Scaffold(
          body: MemberFreezesTab(memberId: 'm-1', today: _today),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1000, 3000);
    view.devicePixelRatio = 1;
  });

  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('no freezes says so, and points at the Actions tab', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _FakeMembershipsRepository());

    expect(find.text('Total days frozen'), findsOneWidget);
    expect(find.text('Freezes on record'), findsOneWidget);
    expect(find.text('Not frozen'), findsOneWidget);
    expect(
      find.text(
        'No freezes on record. Freeze a membership from the Actions tab.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'a finished freeze lists its plan, dates, days and how it ended',
    (WidgetTester tester) async {
      await _pump(
        tester,
        _FakeMembershipsRepository(
          memberships: <Membership>[_membership(frozenDays: 7)],
          freezes: <MembershipFreeze>[
            _freeze(
              plannedUntil: DateTime.utc(2026, 11, 9),
              resumedOn: DateTime.utc(2026, 11, 9),
              days: 7,
              endedBy: 'auto',
              notes: 'Travelling',
            ),
          ],
        ),
      );

      expect(find.text('Half-yearly'), findsOneWidget);
      // The last frozen day is the day before it resumed.
      expect(find.text('02 Nov 2026 – 08 Nov 2026'), findsOneWidget);
      expect(find.text('Resumes 09 Nov 2026'), findsOneWidget);
      expect(find.text('7 days'), findsOneWidget);
      expect(find.text('Auto'), findsOneWidget);
      expect(find.text('Travelling'), findsOneWidget);
      expect(find.text('Not frozen'), findsOneWidget);
      // One on record, and 7 days credited in total.
      expect(
        find.text('Added to the end date when each freeze ends'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ended_by reads in the console\'s words, and an unknown one as --',
    (WidgetTester tester) async {
      await _pump(
        tester,
        _FakeMembershipsRepository(
          freezes: <MembershipFreeze>[
            _freeze(
              id: 'f-staff',
              resumedOn: DateTime.utc(2026, 11, 5),
              days: 3,
              endedBy: 'staff',
            ),
            _freeze(
              id: 'f-future',
              resumedOn: DateTime.utc(2026, 11, 6),
              days: 4,
              // A value a newer backend might add: the list still renders.
              endedBy: 'something_new',
            ),
          ],
        ),
      );

      expect(find.text('Unfrozen early'), findsOneWidget);
      expect(find.text('--'), findsOneWidget);
    },
  );

  testWidgets('a running freeze says it is frozen now, with days left', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeMembershipsRepository(
        memberships: <Membership>[
          _membership(
            status: MembershipStatus.frozen,
            frozenOn: DateTime.utc(2026, 12, 2),
            frozenUntil: DateTime.utc(2026, 12, 9),
          ),
        ],
        freezes: <MembershipFreeze>[
          _freeze(
            frozenOn: DateTime.utc(2026, 12, 2),
            plannedUntil: DateTime.utc(2026, 12, 9),
          ),
        ],
      ),
    );

    expect(find.text('Frozen'), findsOneWidget);
    expect(find.text('Resumes 09 Dec 2026 · 4 days left'), findsOneWidget);
    expect(find.text('Frozen now'), findsOneWidget);
    // Booked 7 days, 4 left.
    expect(find.text('7 days'), findsOneWidget);
    expect(find.text('4 left'), findsOneWidget);
  });

  testWidgets('an open-ended old freeze says to unfreeze it by hand', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeMembershipsRepository(
        memberships: <Membership>[
          _membership(
            status: MembershipStatus.frozen,
            frozenOn: DateTime.utc(2026, 12, 2),
          ),
        ],
        freezes: <MembershipFreeze>[
          _freeze(frozenOn: DateTime.utc(2026, 12, 2)),
        ],
      ),
    );

    expect(
      find.text('3 days so far · no end date, unfreeze by hand'),
      findsOneWidget,
    );
    expect(find.text('When unfrozen'), findsOneWidget);
  });

  testWidgets('days from before the history table are counted and called out', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeMembershipsRepository(
        // 12 days credited on the membership, only 7 of them in a row.
        memberships: <Membership>[_membership(frozenDays: 12)],
        freezes: <MembershipFreeze>[
          _freeze(
            resumedOn: DateTime.utc(2026, 11, 9),
            days: 7,
            endedBy: 'auto',
          ),
        ],
      ),
    );

    expect(find.text('12'), findsOneWidget);
    expect(
      find.text(
        'Includes 5 days from freezes before 2 Dec 2026, not listed below',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the total never reads 0 under rows when memberships fail', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeMembershipsRepository(
        membershipsError: const PostgrestException(
          message: 'permission denied for table memberships',
          code: '42501',
        ),
        freezes: <MembershipFreeze>[
          _freeze(
            resumedOn: DateTime.utc(2026, 11, 9),
            days: 7,
            endedBy: 'auto',
          ),
        ],
      ),
    );

    // Floor of what the rows account for, with no "earlier freezes" note
    // invented from a total that never loaded.
    expect(find.text('7'), findsOneWidget);
    expect(find.textContaining('before 2 Dec 2026'), findsNothing);
    expect(
      find.text('Added to the end date when each freeze ends'),
      findsOneWidget,
    );
  });

  testWidgets('a refused read says so rather than showing an empty history', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeMembershipsRepository(
        error: const PostgrestException(
          message: 'permission denied for table membership_freezes',
          code: '42501',
        ),
      ),
    );

    expect(find.textContaining('refused'), findsOneWidget);
    expect(
      find.text(
        'No freezes on record. Freeze a membership from the Actions tab.',
      ),
      findsNothing,
    );
  });
}
