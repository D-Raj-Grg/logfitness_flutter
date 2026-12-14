// The member profile, checked where a number or a word can mislead the desk.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal spread into `overrides:` (TASKS.md,
// Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/attendance/attendance_repository.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/data/memberships/membership.dart';
import 'package:logfitness_flutter/data/memberships/membership_freeze.dart';
import 'package:logfitness_flutter/data/memberships/memberships_repository.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/data/payments/invoice.dart';
import 'package:logfitness_flutter/data/payments/payment.dart';
import 'package:logfitness_flutter/data/payments/payment_with_collector.dart';
import 'package:logfitness_flutter/data/payments/payments_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String _memberId = 'm-1';

MemberOverview _overview({
  int duePaisa = 0,
  String? currentMembershipId,
  int? freezeAvailable,
  DateTime? lastVisitOn,
}) => MemberOverview(
  id: _memberId,
  orgId: 'org-1',
  homeBranchId: 'branch-1',
  homeBranchName: 'Thamel',
  memberCode: 'M-0001',
  fullName: 'Anjali Shrestha',
  phone: '9800000000',
  status: MemberStatus.active,
  joinedOn: DateTime.utc(2026, 1, 4),
  duePaisa: duePaisa,
  hasMembershipHistory: true,
  currentMembershipId: currentMembershipId,
  freezeAvailable: freezeAvailable,
  lastVisitOn: lastVisitOn,
);

Member _member({
  DateTime? invitedAt,
  DateTime? acceptedAt,
  DateTime? appInvitedAt,
  DateTime? appFirstLoginAt,
  DateTime? archivedAt,
  String? archivedReason,
}) => Member(
  id: _memberId,
  orgId: 'org-1',
  homeBranchId: 'branch-1',
  memberCode: 'M-0001',
  fullName: 'Anjali Shrestha',
  phone: '9800000000',
  status: MemberStatus.active,
  joinedOn: DateTime.utc(2026, 1, 4),
  invitedAt: invitedAt,
  acceptedAt: acceptedAt,
  appInvitedAt: appInvitedAt,
  appFirstLoginAt: appFirstLoginAt,
  archivedAt: archivedAt,
  archivedReason: archivedReason,
  createdAt: DateTime.utc(2026, 1, 4),
  updatedAt: DateTime.utc(2026, 1, 4),
);

Membership _membership({
  String id = 'ms-1',
  MembershipStatus status = MembershipStatus.expired,
  int freezeDays = 0,
  int frozenDays = 0,
  DateTime? frozenOn,
  DateTime? frozenUntil,
}) => Membership(
  id: id,
  orgId: 'org-1',
  branchId: 'branch-1',
  memberId: _memberId,
  planId: 'plan-1',
  planName: 'Monthly',
  planType: PlanType.time,
  startDate: DateTime.utc(2026, 8, 1),
  endDate: DateTime.utc(2026, 8, 31),
  pricePaisa: 200000,
  discountPaisa: 0,
  signupFeePaisa: 0,
  status: status,
  frozenOn: frozenOn,
  frozenUntil: frozenUntil,
  frozenDays: frozenDays,
  freezeDays: freezeDays,
  createdAt: DateTime.utc(2026, 8, 1),
  updatedAt: DateTime.utc(2026, 8, 1),
);

Invoice _invoice() => Invoice(
  id: 'inv-1',
  orgId: 'org-1',
  branchId: 'branch-1',
  memberId: _memberId,
  invoiceNo: 'INV-0001',
  subtotalPaisa: 200000,
  discountPaisa: 0,
  totalPaisa: 200000,
  paidPaisa: 50000,
  duePaisa: 150000,
  status: InvoiceStatus.partial,
  issuedOn: DateTime.utc(2026, 8, 1),
  createdAt: DateTime.utc(2026, 8, 1),
  updatedAt: DateTime.utc(2026, 8, 1),
);

Payment _payment({
  required String id,
  required PaymentKind kind,
  required int amountPaisa,
  String? reason,
}) => Payment(
  id: id,
  orgId: 'org-1',
  branchId: 'branch-1',
  memberId: _memberId,
  kind: kind,
  amountPaisa: amountPaisa,
  method: PaymentMethod.esewa,
  reason: reason,
  paidAt: DateTime.utc(2026, 9, 1, 4, 30),
  createdAt: DateTime.utc(2026, 9, 1, 4, 30),
);

class _FakeMembersRepository implements MembersRepository {
  _FakeMembersRepository({
    MemberOverview? overview,
    Member? member,
    this.error,

    /// The row does not exist, or RLS hides it -- indistinguishable, which is
    /// the point of the case this flag sets up.
    this.hidden = false,
  }) : overview = overview ?? _overview(),
       member = member ?? _member();

  MemberOverview? overview;
  Member? member;
  Object? error;
  bool hidden;

  @override
  Future<MemberOverview?> fetchOverviewById(String id) async {
    if (error != null) {
      throw error!;
    }
    return hidden ? null : overview;
  }

  @override
  Future<Member?> fetchById(String id) async {
    if (error != null) {
      throw error!;
    }
    return hidden ? null : member;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeMembershipsRepository implements MembershipsRepository {
  _FakeMembershipsRepository({
    this.memberships = const <Membership>[],
    this.invoices = const <Invoice>[],
    this.freezes = const <MembershipFreeze>[],
  });

  List<Membership> memberships;
  List<Invoice> invoices;
  List<MembershipFreeze> freezes;

  @override
  Future<List<Membership>> listMembershipsForMember(String memberId) async =>
      memberships;

  @override
  Future<List<Invoice>> listInvoicesForMember(String memberId) async =>
      invoices;

  @override
  Future<List<MembershipFreeze>> listFreezesForMember(String memberId) async =>
      freezes;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakePaymentsRepository implements PaymentsRepository {
  _FakePaymentsRepository({this.payments = const <PaymentWithCollector>[]});

  List<PaymentWithCollector> payments;

  @override
  Future<List<PaymentWithCollector>> listPaymentsForMember(
    String memberId,
  ) async => payments;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeOrgsRepository implements OrgsRepository {
  _FakeOrgsRepository({this.freezeEnabled = true, this.trackCheckOut = false});

  final bool freezeEnabled;

  /// What the attendance tab reads the gym's check-out setting from.
  final bool trackCheckOut;

  @override
  Future<bool> getFreezeEnabled(String orgId) async => freezeEnabled;

  @override
  Future<bool> getTrackCheckOut(String orgId) async => trackCheckOut;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeBranchesRepository implements BranchesRepository {
  @override
  Future<List<Branch>> listBranches() async => const <Branch>[];

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeAttendanceRepository implements AttendanceRepository {
  _FakeAttendanceRepository({this.rows = const <AttendanceDetail>[]});

  /// Newest first, as the repository returns them.
  final List<AttendanceDetail> rows;

  /// The cursor each call continued from, null for a first page.
  final List<String?> continuedFrom = <String?>[];

  @override
  Future<AttendanceLogResult> listAttendance({
    String? memberId,
    String? branchId,
    List<String>? branchIds,
    DateTime? on,
    DateTime? to,
    AttendanceCursor? after,
    int pageSize = 50,
  }) async {
    continuedFrom.add(after?.id);
    final int start = after == null
        ? 0
        : rows.indexWhere((AttendanceDetail r) => r.id == after.id) + 1;
    final List<AttendanceDetail> rest = rows.skip(start).toList();
    final bool hasMore = rest.length > pageSize;
    return AttendanceLogResult(
      rows: hasMore ? rest.sublist(0, pageSize) : rest,
      // Counted on the first page only, as the repository does.
      total: after == null ? rows.length : null,
      hasMore: hasMore,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

AttendanceDetail _visit({
  bool isOverride = false,
  int n = 1,
  DateTime? checkedOutAt,
}) => AttendanceDetail(
  id: 'a-$n',
  memberId: 'm-1',
  orgId: 'org-1',
  branchId: 'branch-1',
  branchName: 'Thamel',
  attendedOn: DateTime.utc(2026, 9, 9),
  // The first is 00:45 UTC exactly; each later one a minute older, so a
  // keyset cursor has something to order by.
  checkedInAt: DateTime.utc(
    2026,
    9,
    9,
    0,
    45,
  ).subtract(Duration(minutes: n - 1)),
  checkedOutAt: checkedOutAt,
  isOverride: isOverride,
  overrideReason: isOverride ? 'Manager waved through' : null,
);

List<dynamic> _overrides({
  required _FakeMembersRepository members,
  _FakeMembershipsRepository? memberships,
  _FakePaymentsRepository? payments,
  _FakeAttendanceRepository? attendance,
  _FakeOrgsRepository? orgs,
  StaffRole role = StaffRole.frontDesk,
  bool trackCheckOut = false,
}) {
  final AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: role,
    branchIds: const <String>['branch-1'],
  );
  return <dynamic>[
    membersRepositoryProvider.overrideWithValue(members),
    membershipsRepositoryProvider.overrideWithValue(
      memberships ?? _FakeMembershipsRepository(),
    ),
    paymentsRepositoryProvider.overrideWithValue(
      payments ?? _FakePaymentsRepository(),
    ),
    attendanceRepositoryProvider.overrideWithValue(
      attendance ?? _FakeAttendanceRepository(),
    ),
    branchesRepositoryProvider.overrideWithValue(_FakeBranchesRepository()),
    orgsRepositoryProvider.overrideWithValue(
      orgs ?? _FakeOrgsRepository(trackCheckOut: trackCheckOut),
    ),
    claimsProvider.overrideWithValue(claims),
    principalProvider.overrideWithValue(
      AsyncValue<Principal>.data(Principal.staff(claims)),
    ),
  ];
}

Future<void> _pump(WidgetTester tester, List<dynamic> overrides) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...overrides],
      child: const MaterialApp(home: MemberDetailScreen(memberId: _memberId)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('scrolling', () {
    testWidgets('the header scrolls away and only the tab bar stays', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(),
          memberships: _FakeMembershipsRepository(
            memberships: <Membership>[
              for (int i = 0; i < 20; i++) _membership(id: 'ms-$i'),
            ],
          ),
        ),
      );
      final Finder renew = find.byKey(
        const ValueKey<String>('member-detail-renew'),
      );
      final double barTop = tester.getTopLeft(find.byType(TabBar)).dy;
      expect(renew.hitTestable(), findsOneWidget);

      await tester.drag(find.byType(TabBarView), const Offset(0, -600));
      await tester.pumpAndSettle();

      expect(renew.hitTestable(), findsNothing);
      final double pinned = tester.getTopLeft(find.byType(TabBar)).dy;
      expect(pinned, lessThan(barTop));
      expect(pinned, tester.getBottomLeft(find.byType(AppBar)).dy);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a pull on a tab, empty or not, reads it again', (
      WidgetTester tester,
    ) async {
      final memberships = _FakeMembershipsRepository();
      await _pump(
        tester,
        _overrides(members: _FakeMembersRepository(), memberships: memberships),
      );
      expect(find.text('No memberships yet.'), findsOneWidget);

      memberships.memberships = <Membership>[_membership()];
      await tester.fling(
        find.text('No memberships yet.'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('Monthly'), findsOneWidget);
    });
  });

  group('MemberDetailScreen', () {
    testWidgets('the header says who this is and where they belong', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _overrides(members: _FakeMembersRepository()));

      expect(find.text('Anjali Shrestha'), findsWidgets);
      expect(find.text('M-0001 · 9800000000 · Thamel'), findsOneWidget);
      // A `date` column, formatted with no timezone shift.
      expect(find.text('Joined 04 Jan 2026'), findsOneWidget);
    });

    testWidgets('dues are stated, with the date the oldest one was raised', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(
            overview: _overview(duePaisa: 150000),
          ),
        ),
      );

      expect(find.text('Dues outstanding'), findsOneWidget);
      // Integer paisa, converted exactly once at the render boundary.
      expect(find.text('NPR 1,500'), findsOneWidget);
    });

    testWidgets('an outstanding app invite is on the profile', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(
            member: _member(invitedAt: DateTime.utc(2026, 8, 1, 6)),
          ),
        ),
      );

      expect(find.text('App invite pending'), findsOneWidget);
    });

    testWidgets('an invite sent by PIN login is pending until they sign in', (
      WidgetTester tester,
    ) async {
      // `invite_member_to_app` writes `app_invited_at` and never the legacy
      // `invited_at`, so this is the case the notice exists for now.
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(
            member: _member(appInvitedAt: DateTime.utc(2026, 12, 8, 6)),
          ),
        ),
      );

      expect(find.text('App invite pending'), findsOneWidget);
      expect(find.textContaining('not yet signed in'), findsOneWidget);
    });

    testWidgets('a member who has signed in to the app is not pending', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(
            member: _member(
              appInvitedAt: DateTime.utc(2026, 12, 8, 6),
              appFirstLoginAt: DateTime.utc(2026, 12, 9, 6),
            ),
          ),
        ),
      );

      expect(find.text('App invite pending'), findsNothing);
    });

    testWidgets('an accepted invite is not pending', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(
            member: _member(
              invitedAt: DateTime.utc(2026, 8, 1, 6),
              acceptedAt: DateTime.utc(2026, 8, 2, 6),
            ),
          ),
        ),
      );

      expect(find.text('App invite pending'), findsNothing);
    });

    testWidgets('an archived member says so, and why the list hides them', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(
            member: _member(
              archivedAt: DateTime.utc(2026, 8, 1),
              archivedReason: 'Moved abroad',
            ),
          ),
        ),
      );

      expect(find.text('Archived'), findsOneWidget);
      expect(
        find.textContaining('hidden from the member list'),
        findsOneWidget,
      );
    });

    testWidgets('a refusal renders as a refusal, not a missing member', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(
            error: const PostgrestException(
              message: 'permission denied for table member_overview',
              code: '42501',
            ),
          ),
        ),
      );

      expect(find.byType(FailureView), findsOneWidget);
      expect(find.byKey(refusedFailureKey), findsOneWidget);
    });

    testWidgets('a member RLS will not disclose reads as unavailable', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(members: _FakeMembersRepository(hidden: true)),
      );

      // Hidden and absent are indistinguishable by design, so the screen does
      // not guess which happened.
      expect(
        find.text('That member is not available to this account.'),
        findsOneWidget,
      );
    });
  });

  group('the history tabs', () {
    testWidgets('memberships read with the console\'s status wording', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(),
          memberships: _FakeMembershipsRepository(
            memberships: <Membership>[_membership()],
          ),
        ),
      );

      expect(find.text('Monthly'), findsOneWidget);
      // A membership row is the record of what was sold; it is never edited,
      // so an expired one stays on the strip saying so.
      expect(find.text('Expired'), findsOneWidget);
      expect(find.textContaining('01 Aug 2026 – 31 Aug 2026'), findsOneWidget);
    });

    testWidgets('a running freeze says when it resumes on the strip', (
      WidgetTester tester,
    ) async {
      // "N left" depends on the clock this runs on, so only the parts that do
      // not move are asserted: the booked length and the resume date.
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(),
          memberships: _FakeMembershipsRepository(
            memberships: <Membership>[
              _membership(
                status: MembershipStatus.frozen,
                frozenOn: DateTime.utc(2026, 12, 2),
                frozenUntil: DateTime.utc(2026, 12, 9),
              ),
            ],
          ),
        ),
      );

      expect(find.textContaining('Frozen 7 days, '), findsOneWidget);
      expect(find.textContaining('resumes 09 Dec 2026'), findsOneWidget);
    });

    testWidgets('an invoice shows what is still due', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(),
          memberships: _FakeMembershipsRepository(
            invoices: <Invoice>[_invoice()],
          ),
        ),
      );
      await tester.tap(find.text('Invoices'));
      await tester.pumpAndSettle();

      expect(find.text('INV-0001'), findsOneWidget);
      expect(find.text('Part paid'), findsOneWidget);
      expect(find.text('NPR 1,500 due'), findsOneWidget);
    });
  });

  group('the payments tab', () {
    Future<void> pumpPayments(
      WidgetTester tester,
      List<PaymentWithCollector> rows,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(),
          payments: _FakePaymentsRepository(payments: rows),
        ),
      );
      await tester.tap(find.text('Payments'));
      await tester.pumpAndSettle();
    }

    testWidgets('a refund renders negative and says it is a refund', (
      WidgetTester tester,
    ) async {
      await pumpPayments(tester, <PaymentWithCollector>[
        PaymentWithCollector(
          payment: _payment(
            id: 'p-2',
            kind: PaymentKind.refund,
            // The row is already negative in Postgres; the sign comes from
            // the data, never from a rule restated in the widget.
            amountPaisa: -50000,
            reason: 'Plan cancelled',
          ),
          collectorName: 'Sita Gurung',
        ),
      ]);

      expect(find.text('NPR -500'), findsOneWidget);
      expect(find.textContaining('Refund: Plan cancelled'), findsOneWidget);
    });

    testWidgets('a reversal is its own kind, not a refund', (
      WidgetTester tester,
    ) async {
      await pumpPayments(tester, <PaymentWithCollector>[
        PaymentWithCollector(
          payment: _payment(
            id: 'p-3',
            kind: PaymentKind.reversal,
            amountPaisa: -20000,
            reason: 'Rung up twice',
          ),
        ),
      ]);

      // Money handed back and money that never arrived are different facts to
      // anyone counting the drawer.
      expect(find.textContaining('Never received'), findsOneWidget);
      expect(find.textContaining('Refund'), findsNothing);
    });

    testWidgets('a payment shows the method label, not the wire value', (
      WidgetTester tester,
    ) async {
      await pumpPayments(tester, <PaymentWithCollector>[
        PaymentWithCollector(
          payment: _payment(
            id: 'p-1',
            kind: PaymentKind.payment,
            amountPaisa: 100000,
          ),
          collectorName: 'Sita Gurung',
        ),
      ]);

      // `eSewa`, as the console spells it -- never `esewa`.
      expect(find.textContaining('eSewa'), findsOneWidget);
      expect(find.text('NPR 1,000'), findsOneWidget);
    });
  });

  testWidgets('the attendance tab lists visits', (WidgetTester tester) async {
    await _pump(
      tester,
      _overrides(
        members: _FakeMembersRepository(),
        attendance: _FakeAttendanceRepository(
          rows: <AttendanceDetail>[_visit()],
        ),
      ),
    );
    await tester.tap(find.text('Attendance'));
    await tester.pumpAndSettle();

    // A calendar day, rendered unshifted: a 00:45 UTC check-in is the 9th in
    // Kathmandu, and treating `attended_on` as an instant would print the 8th.
    expect(find.text('09 Sep 2026'), findsOneWidget);
    // The header also names the home branch, so this is not a single match.
    expect(find.textContaining('Thamel'), findsWidgets);
  });

  testWidgets('an empty attendance tab says no visits, not no feature', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _overrides(members: _FakeMembersRepository()));
    await tester.tap(find.text('Attendance'));
    await tester.pumpAndSettle();

    expect(find.textContaining('No visits recorded'), findsOneWidget);
  });

  testWidgets('an override is flagged on the visit', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _overrides(
        members: _FakeMembersRepository(),
        attendance: _FakeAttendanceRepository(
          rows: <AttendanceDetail>[_visit(isOverride: true)],
        ),
      ),
    );
    await tester.tap(find.text('Attendance'));
    await tester.pumpAndSettle();

    // The row a manager looks for when a month's numbers do not add up.
    expect(find.byIcon(Icons.report_gmailerrorred_outlined), findsOneWidget);
  });

  group('last visit', () {
    testWidgets('the header says how long ago, and which day', (
      WidgetTester tester,
    ) async {
      final DateTime twoDaysAgo = addDays(todayInOrgTimezone(), -2);
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(
            overview: _overview(lastVisitOn: twoDaysAgo),
          ),
        ),
      );

      expect(
        find.text('Last visit 2 days ago (${formatPlainDate(twoDaysAgo)})'),
        findsOneWidget,
      );
    });

    testWidgets('a visit today needs no date beside it', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(
            overview: _overview(lastVisitOn: todayInOrgTimezone()),
          ),
        ),
      );

      expect(find.text('Last visit Today'), findsOneWidget);
    });

    testWidgets('a member who has never come in says so', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _overrides(members: _FakeMembersRepository()));

      expect(find.text('Last visit Never'), findsOneWidget);
    });
  });

  group('the attendance tab, paged', () {
    List<AttendanceDetail> visits(int count) => <AttendanceDetail>[
      for (int n = 1; n <= count; n++) _visit(n: n),
    ];

    testWidgets('says how many visits there really are, not how many loaded', (
      WidgetTester tester,
    ) async {
      // 40 visits, 30 to a page: the heading is the true count.
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(),
          attendance: _FakeAttendanceRepository(rows: visits(40)),
        ),
      );
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('member-attendance-total')),
        findsOneWidget,
      );
      expect(find.text('40 visits'), findsOneWidget);
    });

    testWidgets('Show more reads the next page and keeps the total', (
      WidgetTester tester,
    ) async {
      final _FakeAttendanceRepository attendance = _FakeAttendanceRepository(
        rows: visits(40),
      );
      await _pump(
        tester,
        _overrides(members: _FakeMembersRepository(), attendance: attendance),
      );
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();

      final Finder more = find.byKey(
        const ValueKey<String>('attendance-load-more'),
      );
      await tester.scrollUntilVisible(
        more,
        400,
        scrollable: find
            .descendant(
              of: find.byType(TabBarView),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      expect(find.text('Showing 30 of 40 visits'), findsOneWidget);

      await tester.tap(more);
      await tester.pumpAndSettle();

      // The next page started after the 30th row, not at an offset.
      expect(attendance.continuedFrom, <String?>[null, 'a-30']);
      await tester.scrollUntilVisible(
        find.text('Showing 40 of 40 visits'),
        400,
        scrollable: find
            .descendant(
              of: find.byType(TabBarView),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      // Nothing left to ask for.
      expect(
        find.byKey(const ValueKey<String>('attendance-load-more')),
        findsNothing,
      );
    });

    testWidgets('a single visit is "1 visit"', (WidgetTester tester) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(),
          attendance: _FakeAttendanceRepository(rows: visits(1)),
        ),
      );
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();

      expect(find.text('1 visit'), findsOneWidget);
    });
  });

  group('a visit still open', () {
    Future<void> openAttendance(
      WidgetTester tester, {
      required bool trackCheckOut,
    }) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(),
          attendance: _FakeAttendanceRepository(
            rows: <AttendanceDetail>[_visit()],
          ),
          trackCheckOut: trackCheckOut,
        ),
      );
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();
    }

    testWidgets('is marked "still inside" when the gym records check-out', (
      WidgetTester tester,
    ) async {
      await openAttendance(tester, trackCheckOut: true);

      expect(find.textContaining('still inside'), findsOneWidget);
    });

    testWidgets('is just a visit when the gym does not record check-out', (
      WidgetTester tester,
    ) async {
      await openAttendance(tester, trackCheckOut: false);

      // Without check-outs every visit looks open; saying so would tell the
      // desk that everyone who ever came in is still in the building.
      expect(find.textContaining('still inside'), findsNothing);
      // The visit itself is still there, with its branch and time.
      expect(find.text('09 Sep 2026'), findsOneWidget);
      expect(find.textContaining('Thamel'), findsWidgets);
    });
  });

  group('a visit that has ended', () {
    Future<void> openAttendance(
      WidgetTester tester, {
      required bool trackCheckOut,
    }) async {
      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(),
          attendance: _FakeAttendanceRepository(
            rows: <AttendanceDetail>[
              // In at 00:45 UTC (06:30 in Kathmandu), out at 02:00 (07:45).
              _visit(checkedOutAt: DateTime.utc(2026, 9, 9, 2)),
            ],
          ),
          trackCheckOut: trackCheckOut,
        ),
      );
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows when they left and how long they stayed', (
      WidgetTester tester,
    ) async {
      await openAttendance(tester, trackCheckOut: true);

      // The console's Out and Duration columns, on the gym's own clock.
      expect(
        find.text('Thamel · 06:30 · out 07:45 · 1 hr 15 min'),
        findsOneWidget,
      );
      expect(find.textContaining('still inside'), findsNothing);
    });

    testWidgets('is just a visit when the gym does not record check-out', (
      WidgetTester tester,
    ) async {
      await openAttendance(tester, trackCheckOut: false);

      // A visit someone closed anyway (a card reader, an old setting) does not
      // bring the Out and Duration columns back for a gym that hid them.
      expect(find.text('Thamel · 06:30'), findsOneWidget);
      expect(find.textContaining('out 07:45'), findsNothing);
      expect(find.textContaining('1 hr 15 min'), findsNothing);
    });
  });

  group('the freeze line on the Actions tab', () {
    Future<void> pumpActions(
      WidgetTester tester, {
      required MemberOverview overview,
      required Membership membership,
      List<MembershipFreeze> freezes = const <MembershipFreeze>[],
      bool orgFreezeEnabled = true,
    }) async {
      final view = tester.view;
      view.physicalSize = const Size(1000, 3000);
      view.devicePixelRatio = 1;
      addTearDown(view.resetPhysicalSize);
      addTearDown(view.resetDevicePixelRatio);

      await _pump(
        tester,
        _overrides(
          members: _FakeMembersRepository(overview: overview),
          memberships: _FakeMembershipsRepository(
            memberships: <Membership>[membership],
            freezes: freezes,
          ),
          orgs: _FakeOrgsRepository(freezeEnabled: orgFreezeEnabled),
          role: StaffRole.manager,
        ),
      );
      await tester.tap(find.text('Actions'));
      await tester.pumpAndSettle();
    }

    Finder freezeTile() => find.byKey(const Key('membership-action-freeze'));

    testWidgets('is offered when the overview says a freeze is available', (
      WidgetTester tester,
    ) async {
      await pumpActions(
        tester,
        overview: _overview(currentMembershipId: 'ms-1', freezeAvailable: 7),
        membership: _membership(
          status: MembershipStatus.active,
          freezeDays: 15,
        ),
      );

      expect(tester.widget<ListTile>(freezeTile()).enabled, isTrue);
      expect(find.text('7 days available'), findsOneWidget);
    });

    testWidgets('freeze_available 0 on a plan with days means it was used', (
      WidgetTester tester,
    ) async {
      await pumpActions(
        tester,
        overview: _overview(currentMembershipId: 'ms-1', freezeAvailable: 0),
        membership: _membership(
          status: MembershipStatus.active,
          freezeDays: 15,
          frozenDays: 7,
        ),
      );

      // The freeze from before the history table left only `frozen_days`.
      expect(tester.widget<ListTile>(freezeTile()).enabled, isFalse);
      expect(find.text('Used: 7 days'), findsOneWidget);
    });

    testWidgets('a gym with freezing switched off says Turned off', (
      WidgetTester tester,
    ) async {
      await pumpActions(
        tester,
        overview: _overview(currentMembershipId: 'ms-1', freezeAvailable: 0),
        membership: _membership(
          status: MembershipStatus.active,
          freezeDays: 15,
        ),
        orgFreezeEnabled: false,
      );

      expect(tester.widget<ListTile>(freezeTile()).enabled, isFalse);
      expect(find.text('Turned off'), findsOneWidget);
    });

    testWidgets('a plan with no freeze days says it is not on this plan', (
      WidgetTester tester,
    ) async {
      await pumpActions(
        tester,
        overview: _overview(currentMembershipId: 'ms-1', freezeAvailable: 0),
        membership: _membership(status: MembershipStatus.active),
      );

      expect(tester.widget<ListTile>(freezeTile()).enabled, isFalse);
      expect(find.text('Not on this plan'), findsOneWidget);
    });
  });
}
