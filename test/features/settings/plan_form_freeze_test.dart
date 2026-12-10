// The plan form's "Free freeze days" field: shown for a time plan with the
// console's helper copy, prefilled when editing, written with the plan, and
// absent for a session pack (a pack is never frozen).
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/plans/membership_plan.dart';
import 'package:logfitness_flutter/data/plans/plans_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/plan_form.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/settings/catalogue/plan_form_screen.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

const Key _freezeField = ValueKey<String>('plan-freeze-days');

MembershipPlan _plan({
  PlanType type = PlanType.time,
  int freezeDays = 0,
}) => MembershipPlan(
  id: 'plan-1',
  orgId: 'org-1',
  name: 'Half-yearly',
  planType: type,
  durationDays: type == PlanType.time ? 180 : null,
  sessionCount: type == PlanType.sessionPack ? 10 : null,
  pricePaisa: 900000,
  signupFeePaisa: 0,
  branchIds: const <String>[],
  isActive: true,
  freezeDays: freezeDays,
  sortOrder: 0,
  createdAt: DateTime.utc(2026, 9, 1),
  updatedAt: DateTime.utc(2026, 9, 1),
);

class _FakePlans implements PlansRepository {
  final List<PlanValues> created = <PlanValues>[];
  final List<PlanValues> updated = <PlanValues>[];

  @override
  Future<String> createPlan({
    required String orgId,
    required PlanValues values,
  }) async {
    created.add(values);
    return 'new';
  }

  @override
  Future<void> updatePlan(String planId, PlanValues values) async {
    updated.add(values);
  }

  @override
  Future<List<MembershipPlan>> listPlans() async => const <MembershipPlan>[];

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester,
  _FakePlans plans, {
  MembershipPlan? plan,
}) async {
  const AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: StaffRole.owner,
    branchIds: <String>[],
  );
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        plansRepositoryProvider.overrideWithValue(plans),
        claimsProvider.overrideWithValue(claims),
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
        branchesProvider.overrideWith((ref) async => <Branch>[]),
      ],
      child: MaterialApp(home: PlanFormScreen(plan: plan)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a time plan asks for free freeze days, with the console\'s help', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _FakePlans());

    expect(find.text('Free freeze days'), findsOneWidget);
    expect(
      find.text(
        '0 means this plan cannot be frozen. A member can freeze once, for at '
        'most 7 days.',
      ),
      findsOneWidget,
    );
    // New plans start at 0 -- freezing is a perk the owner grants.
    expect(
      tester.widget<TextField>(find.byKey(_freezeField)).controller!.text,
      '0',
    );
  });

  testWidgets('editing shows the plan\'s days, and saving writes them', (
    WidgetTester tester,
  ) async {
    final _FakePlans plans = _FakePlans();
    await _pump(tester, plans, plan: _plan(freezeDays: 15));

    expect(
      tester.widget<TextField>(find.byKey(_freezeField)).controller!.text,
      '15',
    );

    await tester.enterText(find.byKey(_freezeField), '30');
    await tester.tap(find.byKey(const ValueKey<String>('plan-form-save')));
    await tester.pumpAndSettle();

    expect(plans.updated.single.freezeDays, 30);
  });

  testWidgets('a number outside 0-30 is refused on the field', (
    WidgetTester tester,
  ) async {
    final _FakePlans plans = _FakePlans();
    await _pump(tester, plans, plan: _plan());

    await tester.enterText(find.byKey(_freezeField), '45');
    await tester.tap(find.byKey(const ValueKey<String>('plan-form-save')));
    await tester.pumpAndSettle();

    expect(find.text('At most 30 days'), findsOneWidget);
    expect(plans.updated, isEmpty);
  });

  testWidgets('a session pack has no freeze field', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _FakePlans(), plan: _plan(type: PlanType.sessionPack));

    expect(find.byKey(_freezeField), findsNothing);
    expect(find.text('Free freeze days'), findsNothing);
  });
}
