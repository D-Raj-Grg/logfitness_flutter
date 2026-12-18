// The optional sale on the registration form, checked where it can take money
// that never changed hands -- or send a payload the RPC refuses.
//
// Three of the four tests below are regressions from 2026-09-11:
//  * the plan picker was empty for an owner, because the branch options came
//    off a claim that is empty by design for that role;
//  * the amount box was free-typed with no paid/part/unpaid choice, so the
//    fastest path through the form recorded a payment nobody made;
//  * a discount was sent without a reason, which `register_member` refuses
//    outright (`20260910130100_discount_reason_rpcs.sql`).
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
import 'package:logfitness_flutter/data/members/member_rpc_results.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/data/fees/fee.dart';
import 'package:logfitness_flutter/data/fees/fees_repository.dart'
    show FeeSetup;
import 'package:logfitness_flutter/data/plans/membership_plan.dart';
import 'package:logfitness_flutter/data/plans/plans_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/common/payment_status_choice.dart';
import 'package:logfitness_flutter/features/members/register_member_screen.dart';
import 'package:logfitness_flutter/features/members/widgets/blood_group_field.dart';
import 'package:logfitness_flutter/features/members/widgets/sale_form_kit.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:logfitness_flutter/features/settings/catalogue/fee_providers.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

MembershipPlan _plan(
  String id,
  String name, {
  int pricePaisa = 300000,
  int signupFeePaisa = 0,
}) => MembershipPlan(
  id: id,
  orgId: 'org-1',
  name: name,
  planType: PlanType.time,
  durationDays: 30,
  sessionCount: null,
  pricePaisa: pricePaisa,
  signupFeePaisa: signupFeePaisa,
  branchIds: const <String>[],
  isActive: true,
  sortOrder: 0,
  createdAt: DateTime.utc(2026, 1, 1),
  updatedAt: DateTime.utc(2026, 1, 1),
);

Branch _branch(String id, String name) => Branch(
  id: id,
  orgId: 'org-1',
  name: name,
  status: BranchStatus.active,
  createdAt: DateTime.utc(2026, 1, 1),
  updatedAt: DateTime.utc(2026, 1, 1),
);

class _FakePlansRepository implements PlansRepository {
  _FakePlansRepository({this.plans = const <MembershipPlan>[]});

  final List<MembershipPlan> plans;
  String? lastBranchId;

  @override
  Future<List<MembershipPlan>> listPlansForBranch(String branchId) async {
    lastBranchId = branchId;
    return plans;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeMembersRepository implements MembersRepository {
  Map<String, Object?>? lastCall;

  @override
  Future<RegisterMemberResult> registerMember({
    required String fullName,
    required String phone,
    required String homeBranchId,
    String? email,
    DateTime? dateOfBirth,
    MemberGender? gender,
    String? address,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? notes,
    String? profession,
    String? bloodGroup,
    String? planId,
    int discountPaisa = 0,
    int amountPaidPaisa = 0,
    PaymentMethod method = PaymentMethod.cash,
    String? referenceNo,
    DateTime? startDate,
    DiscountReason? discountReason,
    String? discountNote,
  }) async {
    lastCall = <String, Object?>{
      'homeBranchId': homeBranchId,
      'profession': profession,
      'bloodGroup': bloodGroup,
      'planId': planId,
      'discountPaisa': discountPaisa,
      'discountReason': discountReason,
      'discountNote': discountNote,
      'amountPaidPaisa': amountPaidPaisa,
      'method': method,
      'referenceNo': referenceNo,
    };
    return const RegisterMemberResult(
      memberId: 'm-1',
      memberCode: 'GT-0001',
      sold: true,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

AppClaims _claims(StaffRole role, List<String> branchIds) => AppClaims(
  orgId: 'org-1',
  staffId: 'staff-1',
  staffRole: role,
  branchIds: branchIds,
);

Future<void> _pump(
  WidgetTester tester, {
  required _FakeMembersRepository members,
  required _FakePlansRepository plans,
  StaffRole role = StaffRole.owner,
  List<String> claimedBranches = const <String>[],
  List<Branch> branches = const <Branch>[],
  FeeSetup feeSetup = FeeSetup.legacy,
  Set<StaffCapability>? capabilities,
  String? visitorId,
  // Overrides [feeSetup] with a read the test completes by hand, to pin what
  // the form does while the fees are still being read.
  Future<FeeSetup>? feeSetupFuture,
  // Overrides both with a read that runs afresh each time the provider is
  // (re)built, so a test can fail the first read and let a retry succeed.
  Future<FeeSetup> Function()? feeSetupRead,
  bool settle = true,
}) async {
  final claims = _claims(role, claimedBranches);

  await tester.pumpWidget(
    ProviderScope(
      // No automatic retry: Riverpod's default re-runs a failed read after a
      // backoff, which `pumpAndSettle` would let succeed before the test could
      // see the failure it is about.
      retry: (_, _) => null,
      overrides: [
        if (capabilities != null)
          staffCapabilitiesProvider.overrideWithValue(capabilities),
        claimsProvider.overrideWithValue(claims),
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
        branchesProvider.overrideWith((ref) => branches),
        plansRepositoryProvider.overrideWithValue(plans),
        membersRepositoryProvider.overrideWithValue(members),
        feeSetupProvider.overrideWith(
          (ref) =>
              feeSetupRead?.call() ??
              feeSetupFuture ??
              Future<FeeSetup>.value(feeSetup),
        ),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        home: RegisterMemberScreen(visitorId: visitorId),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Fills the two required member fields and makes sure the sale is on. It
/// starts on; this only taps the switch if a test turned it off.
///
/// [settle] false for a form that is waiting on the fees: its progress bar
/// animates forever, so `pumpAndSettle` would never return.
Future<void> _startSale(WidgetTester tester, {bool settle = true}) =>
    _setSale(tester, on: true, settle: settle);

Future<void> _setSale(
  WidgetTester tester, {
  required bool on,
  bool settle = true,
}) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Full name'),
    'Anjali Shrestha',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Phone'),
    '9800000000',
  );
  final toggle = find.byKey(const ValueKey<String>('register-sell-plan'));
  await tester.scrollUntilVisible(
    toggle,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(toggle);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // Long enough for the scroll to land, so the tap hits the switch.
    await tester.pump(const Duration(milliseconds: 500));
  }
  final SwitchListTile tile = tester.widget<SwitchListTile>(toggle);
  if (tile.value == on) {
    return;
  }
  if (settle) {
    await tester.tap(toggle);
  } else {
    // A form still waiting on the fees never settles (its skeleton animates),
    // so the scroll may not have landed for a hit-tested tap. Flip the switch
    // through its own callback instead.
    tile.onChanged!(on);
  }
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Future<void> _pickPlan(WidgetTester tester, String name) async {
  final picker = find.byKey(const ValueKey<String>('register-plan-branch-a'));
  await tester.scrollUntilVisible(
    picker,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(picker);
  await tester.pumpAndSettle();
  await tester.tap(picker);
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  final submit = find.byKey(const ValueKey<String>('register-submit'));
  await tester.scrollUntilVisible(
    submit,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(submit);
  await tester.pumpAndSettle();
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('without payments.collect no plan is offered or sent', (
    tester,
  ) async {
    final members = _FakeMembersRepository();
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(),
      role: StaffRole.frontDesk,
      claimedBranches: const <String>['branch-a'],
      branches: <Branch>[_branch('branch-a', 'Thamel')],
      capabilities: const <StaffCapability>{},
    );

    expect(find.text('Sell a plan now'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Anjali Shrestha',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone'),
      '9800000000',
    );
    await _submit(tester);

    expect(members.lastCall, isNotNull);
    expect(members.lastCall!['planId'], isNull);
  });

  testWidgets('nor from a walk-in', (tester) async {
    await _pump(
      tester,
      members: _FakeMembersRepository(),
      plans: _FakePlansRepository(),
      capabilities: const <StaffCapability>{},
      visitorId: 'v-1',
    );

    expect(find.text('Register walk-in'), findsOneWidget);
    expect(find.text('Sell a plan now'), findsNothing);
  });

  testWidgets('an owner is offered the plans of the branch they pick', (
    tester,
  ) async {
    // The 2026-09-11 bug: an owner's `branch_ids` claim is empty, the form
    // therefore resolved no home branch, and the catalogue was never queried
    // at all -- an empty picker with nothing to say why.
    final plans = _FakePlansRepository(
      plans: <MembershipPlan>[_plan('p-1', 'Gym Only')],
    );
    await _pump(
      tester,
      members: _FakeMembersRepository(),
      plans: plans,
      branches: <Branch>[_branch('branch-a', 'Thamel')],
    );

    await _startSale(tester);

    expect(plans.lastBranchId, 'branch-a');
    expect(find.text('Gym Only'), findsNothing, reason: 'not picked yet');

    await _pickPlan(tester, 'Gym Only');
    // Scoped to the picker: the plan's name is now also a line of the Summary
    // section (it used to hide inside a collapsed bar), so a bare text finder
    // matches twice. What this test asserts -- the pick landed -- is unchanged.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('register-plan-branch-a')),
        matching: find.text('Gym Only'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('paid in full prefills the price, and records exactly that', (
    tester,
  ) async {
    final members = _FakeMembersRepository();
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(
        plans: <MembershipPlan>[
          _plan('p-1', 'Gym Only', pricePaisa: 300000, signupFeePaisa: 50000),
        ],
      ),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
    );

    await _startSale(tester);
    await _pickPlan(tester, 'Gym Only');

    // Price plus the joining fee, which a member being registered always pays.
    final amount = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('register-amount-paid')),
        matching: find.byType(TextField),
      ),
    );
    expect(amount.controller?.text, '3500');
    expect(amount.readOnly, isTrue, reason: 'full is not a typed figure');

    await _submit(tester);

    expect(members.lastCall!['amountPaidPaisa'], 350000);
    expect(members.lastCall!['planId'], 'p-1');
    expect(members.lastCall!['discountPaisa'], 0);
    expect(members.lastCall!['discountReason'], isNull);
  });

  testWidgets(
    'with the fees catalogue on, the sale quotes and records the fees',
    (tester) async {
      final members = _FakeMembersRepository();
      await _pump(
        tester,
        members: members,
        // The plan's own legacy joining fee (50000) must not be charged at all
        // once the org is switched: the catalogue replaces it.
        plans: _FakePlansRepository(
          plans: <MembershipPlan>[
            _plan('p-1', 'Gym Only', pricePaisa: 300000, signupFeePaisa: 50000),
          ],
        ),
        branches: <Branch>[_branch('branch-a', 'Thamel')],
        feeSetup: const FeeSetup(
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
            Fee(
              id: 'f-card',
              orgId: 'org-1',
              name: 'Card fee',
              chargeRule: FeeChargeRule.once,
              amountPaisa: 20000,
              allPlans: true,
              planIds: <String>[],
              isActive: true,
              sortOrder: 1,
            ),
          ],
          catalogueEnabled: true,
          standardSignupFeePaisa: 0,
        ),
      );

      await _startSale(tester);
      await _pickPlan(tester, 'Gym Only');

      final amount = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('register-amount-paid')),
          matching: find.byType(TextField),
        ),
      );
      // 3000 plan + 500 registration + 200 card, one line each in the summary.
      expect(amount.controller?.text, '3700');
      expect(find.text('Registration fee'), findsWidgets);
      expect(find.text('Card fee'), findsWidgets);

      await _submit(tester);
      expect(members.lastCall!['amountPaidPaisa'], 370000);
    },
  );

  testWidgets('no plan is offered, and no sale can be recorded, while the fees '
      'are still being read', (tester) async {
    // Quoting before the read would quote the legacy joining fee, which on a
    // catalogue org is not what the RPC charges.
    final members = _FakeMembersRepository();
    final Completer<FeeSetup> late = Completer<FeeSetup>();
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(
        plans: <MembershipPlan>[
          _plan('p-1', 'Gym Only', pricePaisa: 300000, signupFeePaisa: 50000),
        ],
      ),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
      feeSetupFuture: late.future,
    );

    await _startSale(tester, settle: false);

    expect(
      find.byKey(const ValueKey<String>('register-plan-branch-a')),
      findsNothing,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('register-submit')),
          )
          .onPressed,
      isNull,
      reason: 'a sale that cannot be quoted cannot be recorded',
    );
    expect(members.lastCall, isNull);

    late.complete(
      const FeeSetup(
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
      ),
    );
    await tester.pumpAndSettle();

    // Read: the plan is offered, and the figure on screen is the catalogue's
    // (3000 plan + 500 registration), not the legacy 50000 joining fee.
    await _pickPlan(tester, 'Gym Only');
    final amount = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('register-amount-paid')),
        matching: find.byType(TextField),
      ),
    );
    expect(amount.controller?.text, '3500');

    await _submit(tester);
    expect(members.lastCall!['amountPaidPaisa'], 350000);
  });

  testWidgets('a failed fee read says so and can be retried, instead of '
      'quoting the legacy fee', (tester) async {
    final members = _FakeMembersRepository();
    int reads = 0;
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(
        plans: <MembershipPlan>[
          _plan('p-1', 'Gym Only', pricePaisa: 300000, signupFeePaisa: 50000),
        ],
      ),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
      feeSetupRead: () async {
        reads++;
        if (reads == 1) {
          throw Exception('the fees could not be read');
        }
        return const FeeSetup(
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
      },
    );

    await _startSale(tester);

    expect(
      find.byKey(const ValueKey<String>('register-plan-branch-a')),
      findsNothing,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('register-submit')),
          )
          .onPressed,
      isNull,
    );
    // Said beside the disabled button, not left to be puzzled out.
    expect(
      find.descendant(
        of: find.byKey(SaleSummaryBar.dockedBarKey),
        matching: find.text(
          "Fees didn't load. Try again above, or turn the sale off.",
        ),
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(reads, 2);

    await _pickPlan(tester, 'Gym Only');
    final amount = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('register-amount-paid')),
        matching: find.byType(TextField),
      ),
    );
    expect(amount.controller?.text, '3500');

    await _submit(tester);
    expect(members.lastCall!['amountPaidPaisa'], 350000);
  });

  testWidgets('registering without a plan needs no fees, so it is not held up '
      'by them', (tester) async {
    final members = _FakeMembersRepository();
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
      feeSetupFuture: Completer<FeeSetup>().future,
      settle: false,
    );

    // The sale starts on; with the fees still loading its skeleton animates
    // forever, so nothing here may wait for the form to settle.
    await _setSale(tester, on: false, settle: false);
    await tester.pumpAndSettle();
    await _submit(tester);

    debugPrint(
      tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(' | '),
    );
    expect(members.lastCall, isNotNull);
    expect(members.lastCall!['planId'], isNull);
    expect(members.lastCall!['amountPaidPaisa'], 0);
  });

  testWidgets('unpaid sends no money at all, and hides the amount', (
    tester,
  ) async {
    final members = _FakeMembersRepository();
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(
        plans: <MembershipPlan>[_plan('p-1', 'Gym Only')],
      ),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
    );

    await _startSale(tester);
    await _pickPlan(tester, 'Gym Only');

    final unpaid = find.byKey(paymentStatusKey(PaymentStatus.unpaid));
    await tester.scrollUntilVisible(
      unpaid,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(unpaid);
    await tester.pumpAndSettle();
    await tester.tap(unpaid);
    await tester.pumpAndSettle();

    // The amount is gone, not merely emptied: an unmounted field cannot be
    // left holding a figure nobody meant to send.
    expect(
      find.byKey(const ValueKey<String>('register-amount-paid')),
      findsNothing,
    );

    await _submit(tester);

    expect(members.lastCall!['amountPaidPaisa'], 0);
    expect(members.lastCall!['referenceNo'], isNull);
    expect(members.lastCall!['planId'], 'p-1');
  });

  testWidgets('a discount cannot be sent without the reason the RPC demands', (
    tester,
  ) async {
    final members = _FakeMembersRepository();
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(
        plans: <MembershipPlan>[_plan('p-1', 'Gym Only', pricePaisa: 300000)],
      ),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
    );

    await _startSale(tester);
    await _pickPlan(tester, 'Gym Only');

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Discount'),
      '500',
    );
    await tester.pumpAndSettle();

    // Refused here rather than by Postgres: `register_member` raises
    // `check_violation` for a discount with no reason, which reaches the desk
    // as a failed registration rather than a missing field.
    await _submit(tester);
    expect(members.lastCall, isNull);

    // The summary bar is docked over the bottom of the screen, so a field the
    // list has merely built (inside its cache extent) can sit under it:
    // scroll it fully clear before tapping.
    // Upwards: the failed submit left the form scrolled to the button, and
    // the reason picker sits above it.
    final reason = find.byKey(
      const ValueKey<String>('register-discount-reason'),
    );
    await tester.scrollUntilVisible(
      reason,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(reason);
    await tester.pumpAndSettle();
    await tester.tap(reason);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Student').last);
    await tester.pumpAndSettle();

    await _submit(tester);

    expect(members.lastCall!['discountPaisa'], 50000);
    expect(members.lastCall!['discountReason'], DiscountReason.student);
    // Paid in full follows the discount down, rather than leaving the old
    // full price sitting in a read-only box.
    expect(members.lastCall!['amountPaidPaisa'], 250000);
  });

  testWidgets('the sale is on by default', (tester) async {
    await _pump(
      tester,
      members: _FakeMembersRepository(),
      plans: _FakePlansRepository(
        plans: <MembershipPlan>[_plan('p-1', 'Gym Only')],
      ),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
    );

    final SwitchListTile toggle = tester.widget<SwitchListTile>(
      find.byKey(const ValueKey<String>('register-sell-plan')),
    );
    expect(toggle.value, isTrue);
    expect(find.text('Register and sell plan'), findsOneWidget);
  });

  testWidgets('a branch that sells no plans starts with the sale off, and '
      'says why when it is turned on', (tester) async {
    final members = _FakeMembersRepository();
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
    );

    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const ValueKey<String>('register-sell-plan')),
          )
          .value,
      isFalse,
    );

    await _setSale(tester, on: true);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('register-submit')),
          )
          .onPressed,
      isNull,
    );
    expect(
      find.descendant(
        of: find.byKey(SaleSummaryBar.dockedBarKey),
        matching: find.text(
          'No plans on sale at this branch. Turn the sale off to register.',
        ),
      ),
      findsOneWidget,
    );

    await _setSale(tester, on: false);
    await _submit(tester);
    expect(members.lastCall!['planId'], isNull);
  });

  testWidgets('profession and blood group are sent when set', (tester) async {
    final members = _FakeMembersRepository();
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Anjali Shrestha',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone'),
      '9800000000',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('register-more-details')),
    );
    await tester.pumpAndSettle();

    final profession = find.byKey(
      const ValueKey<String>('register-profession'),
    );
    await tester.ensureVisible(profession);
    await tester.pumpAndSettle();
    await tester.enterText(profession, '  Teacher  ');

    await tester.ensureVisible(find.byKey(BloodGroupField.fieldKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BloodGroupField.fieldKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('O+').last);
    await tester.pumpAndSettle();

    await _submit(tester);

    expect(members.lastCall!['profession'], 'Teacher');
    expect(members.lastCall!['bloodGroup'], 'O+');
  });

  testWidgets('left blank, neither is sent', (tester) async {
    final members = _FakeMembersRepository();
    await _pump(
      tester,
      members: members,
      plans: _FakePlansRepository(),
      branches: <Branch>[_branch('branch-a', 'Thamel')],
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Anjali Shrestha',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone'),
      '9800000000',
    );
    await _submit(tester);

    expect(members.lastCall!['profession'], isNull);
    expect(members.lastCall!['bloodGroup'], isNull);
  });
}
