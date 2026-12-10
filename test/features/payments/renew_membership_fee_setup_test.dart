// The renew screen must not quote a sale before it knows how the org charges.
//
// While the fee read is in flight, or after it failed, the only quote on hand
// is the legacy joining fee -- which on a catalogue org is not what
// `renew_membership` charges. So there is no form and no submit until the read
// has a value; a failed read says so and offers a retry.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal (TASKS.md, Discovered, 2026-09-05).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/fees/fee.dart';
import 'package:logfitness_flutter/data/fees/fees_repository.dart'
    show FeeSetup;
import 'package:logfitness_flutter/data/memberships/membership_rpc_results.dart';
import 'package:logfitness_flutter/data/memberships/memberships_repository.dart';
import 'package:logfitness_flutter/data/plans/membership_plan.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/payments/payment_queries.dart';
import 'package:logfitness_flutter/features/payments/renew_membership_screen.dart';
import 'package:logfitness_flutter/features/settings/catalogue/fee_providers.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

const Key _submitKey = ValueKey<String>('renew-submit');

/// The plan's own legacy joining fee (100000) must never be charged once the
/// org is on the catalogue: the catalogue replaces it, it does not add to it.
final MembershipPlan _plan = MembershipPlan(
  id: 'plan-1',
  orgId: 'org-1',
  name: 'Gym Quarterly',
  planType: PlanType.time,
  durationDays: 90,
  sessionCount: null,
  pricePaisa: 600000,
  signupFeePaisa: 100000,
  branchIds: const <String>[],
  isActive: true,
  sortOrder: 0,
  createdAt: DateTime.utc(2026, 1, 1),
  updatedAt: DateTime.utc(2026, 1, 1),
);

/// A catalogue org: one registration fee of 500.00 on every plan.
const FeeSetup _catalogue = FeeSetup(
  fees: <Fee>[
    Fee(
      id: 'f-reg',
      orgId: 'org-1',
      name: 'Registration fee',
      chargeRule: FeeChargeRule.once,
      amountPaisa: 50000,
      allPlans: true,
      planIds: <String>[],
      isActive: true,
      sortOrder: 0,
    ),
  ],
  catalogueEnabled: true,
  standardSignupFeePaisa: 0,
);

Branch _branch() => Branch(
  id: 'branch-a',
  orgId: 'org-1',
  name: 'Lazimpat',
  status: BranchStatus.active,
  createdAt: DateTime.utc(2026, 1, 1),
  updatedAt: DateTime.utc(2026, 1, 1),
);

/// Records what a renewal would have sent, then refuses it, so the screen
/// stays put (a success pops it and reaches for the document actions).
class _FakeMemberships implements MembershipsRepository {
  final List<Map<String, Object?>> renewals = <Map<String, Object?>>[];

  @override
  Future<RenewMembershipResult> renewMembership({
    required String memberId,
    required String planId,
    required String branchId,
    DateTime? startDate,
    int discountPaisa = 0,
    int amountPaidPaisa = 0,
    PaymentMethod method = PaymentMethod.cash,
    String? referenceNo,
    String? notes,
    DiscountReason? discountReason,
    String? discountNote,
  }) async {
    renewals.add(<String, Object?>{
      'planId': planId,
      'discountPaisa': discountPaisa,
      'amountPaidPaisa': amountPaidPaisa,
    });
    throw const AppFailure(FailureKind.refused, 'Stopped by the test.');
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _mount(
  WidgetTester tester, {
  required _FakeMemberships memberships,
  required Future<FeeSetup> Function() readFees,
}) async {
  const AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: StaffRole.manager,
    branchIds: <String>['branch-a'],
  );
  await tester.pumpWidget(
    ProviderScope(
      // No automatic retry: Riverpod's default re-runs a failed read after a
      // backoff, which `pump` would let succeed before the test could see the
      // failure it is about.
      retry: (_, _) => null,
      overrides: [
        claimsProvider.overrideWithValue(claims),
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
        branchesProvider.overrideWith((ref) => <Branch>[_branch()]),
        membershipsRepositoryProvider.overrideWithValue(memberships),
        feeSetupProvider.overrideWith((ref) => readFees()),
        sellablePlansProvider.overrideWith(
          (ref, String branchId) async => <MembershipPlan>[_plan],
        ),
        // A first membership: every once-fee applies.
        memberMembershipsProvider.overrideWith(
          (ref, String memberId) async => const [],
        ),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        home: const RenewMembershipScreen(
          memberId: 'member-1',
          memberName: 'Anjali',
        ),
      ),
    ),
  );
}

Future<void> _pickPlanAndSubmit(WidgetTester tester) async {
  final Finder picker = find.byKey(
    const ValueKey<String>('renew-plan-branch-a'),
  );
  await tester.scrollUntilVisible(
    picker,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(picker);
  await tester.pumpAndSettle();
  await tester.tap(picker);
  await tester.pumpAndSettle();
  await tester.tap(find.text(_plan.name).last);
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(_submitKey));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no form and no submit while the fees are still being read', (
    tester,
  ) async {
    final _FakeMemberships memberships = _FakeMemberships();
    final Completer<FeeSetup> late = Completer<FeeSetup>();
    await _mount(tester, memberships: memberships, readFees: () => late.future);
    // `pump`, not `pumpAndSettle`: the spinner animates until the read lands.
    await tester.pump();
    await tester.pump();

    expect(find.byKey(asyncLoadingKey), findsOneWidget);
    expect(find.byKey(_submitKey), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('renew-plan-branch-a')),
      findsNothing,
    );
    expect(memberships.renewals, isEmpty);

    late.complete(_catalogue);
    await tester.pumpAndSettle();

    // Read: the form is there, and the sale is quoted from the catalogue
    // (6000 plan + 500 registration), not from the plan's legacy 1000 fee.
    expect(find.byKey(_submitKey), findsOneWidget);
    await _pickPlanAndSubmit(tester);
    expect(memberships.renewals.single['planId'], 'plan-1');
    expect(memberships.renewals.single['amountPaidPaisa'], 650000);
  });

  testWidgets('a failed fee read shows the failure with a retry, and no '
      'submit', (tester) async {
    final _FakeMemberships memberships = _FakeMemberships();
    int reads = 0;
    await _mount(
      tester,
      memberships: memberships,
      readFees: () async {
        reads++;
        if (reads == 1) {
          throw Exception('the fees could not be read');
        }
        return _catalogue;
      },
    );
    await tester.pumpAndSettle();

    expect(find.byKey(failureViewKey), findsOneWidget);
    expect(find.byKey(failureRetryKey), findsOneWidget);
    expect(find.byKey(_submitKey), findsNothing);
    expect(memberships.renewals, isEmpty);

    await tester.tap(find.byKey(failureRetryKey));
    await tester.pumpAndSettle();
    expect(reads, 2);

    // The retry read the catalogue, so the sale is quoted from it.
    expect(find.byKey(failureViewKey), findsNothing);
    expect(find.byKey(_submitKey), findsOneWidget);
    await _pickPlanAndSubmit(tester);
    expect(memberships.renewals.single['amountPaidPaisa'], 650000);
  });
}
