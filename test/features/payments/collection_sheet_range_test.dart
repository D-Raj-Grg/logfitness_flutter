// The drawer's date window on screen: the quick-range chips and the From
// picker reach `daily_collection` as the dates the console would send, and the
// sheet says which window it is showing.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal spread into `overrides:` (TASKS.md,
// Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/payments/payment_rpc_results.dart';
import 'package:logfitness_flutter/data/payments/payments_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/day_range.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/payments/collection_sheet_screen.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

class _Call {
  _Call(this.on, this.to);
  final DateTime? on;
  final DateTime? to;
}

class _FakePaymentsRepository implements PaymentsRepository {
  _FakePaymentsRepository({this.rows = const <DailyCollectionRow>[]});

  final List<DailyCollectionRow> rows;
  final List<_Call> calls = <_Call>[];

  @override
  Future<List<DailyCollectionRow>> dailyCollection({
    DateTime? on,
    DateTime? to,
    List<String>? branchIds,
  }) async {
    calls.add(_Call(on, to));
    return rows;
  }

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

Future<void> _pump(WidgetTester tester, _FakePaymentsRepository repo) async {
  const AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: StaffRole.frontDesk,
    branchIds: <String>['branch-1'],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        paymentsRepositoryProvider.overrideWithValue(repo),
        branchesRepositoryProvider.overrideWithValue(_FakeBranchesRepository()),
        claimsProvider.overrideWithValue(claims),
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
      ],
      child: const MaterialApp(home: CollectionSheetScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _title() => find.byKey(const ValueKey<String>('collection-title'));

void main() {
  testWidgets('opens on today and leaves the day to the database', (
    tester,
  ) async {
    final _FakePaymentsRepository repo = _FakePaymentsRepository();
    await _pump(tester, repo);

    // Neither end is sent: `daily_collection` resolves the org's today.
    expect(repo.calls.single.on, isNull);
    expect(repo.calls.single.to, isNull);
    expect(tester.widget<Text>(_title()).data, 'Today');
    expect(find.text('Nothing has been collected yet today.'), findsOneWidget);
  });

  testWidgets('Last 7 days sends today-6 .. today, the org\'s today', (
    tester,
  ) async {
    final _FakePaymentsRepository repo = _FakePaymentsRepository();
    await _pump(tester, repo);

    await tester.tap(
      find.byKey(const ValueKey<String>('collection-chip-last7')),
    );
    await tester.pumpAndSettle();

    final DateTime today = todayInOrgTimezone();
    expect(repo.calls.last.on, addDays(today, -6));
    expect(repo.calls.last.to, today);
    expect(
      tester.widget<Text>(_title()).data,
      '${formatPlainDate(addDays(today, -6))} – ${formatPlainDate(today)}',
    );
    expect(
      find.text(
        'Nothing was collected from ${formatPlainDate(addDays(today, -6))} '
        'to ${formatPlainDate(today)}.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Last 30 days sends today-29 .. today', (tester) async {
    final _FakePaymentsRepository repo = _FakePaymentsRepository();
    await _pump(tester, repo);

    await tester.tap(
      find.byKey(const ValueKey<String>('collection-chip-last30')),
    );
    await tester.pumpAndSettle();

    final DateTime today = todayInOrgTimezone();
    expect(repo.calls.last.on, addDays(today, -29));
    expect(repo.calls.last.to, today);
  });

  testWidgets('Today puts the window back to the open default', (tester) async {
    final _FakePaymentsRepository repo = _FakePaymentsRepository();
    await _pump(tester, repo);
    await tester.tap(
      find.byKey(const ValueKey<String>('collection-chip-last7')),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('collection-chip-today')),
    );
    await tester.pumpAndSettle();

    expect(repo.calls.last.on, isNull);
    expect(repo.calls.last.to, isNull);
    expect(tester.widget<Text>(_title()).data, 'Today');
  });

  testWidgets('the chip that matches the window is the selected one', (
    tester,
  ) async {
    await _pump(tester, _FakePaymentsRepository());

    ChoiceChip chip(String id) => tester.widget<ChoiceChip>(
      find.byKey(ValueKey<String>('collection-chip-$id')),
    );
    expect(chip('today').selected, isTrue);
    expect(chip('last7').selected, isFalse);

    await tester.tap(
      find.byKey(const ValueKey<String>('collection-chip-last7')),
    );
    await tester.pumpAndSettle();

    expect(chip('today').selected, isFalse);
    expect(chip('last7').selected, isTrue);
    expect(chip('last30').selected, isFalse);
  });

  testWidgets('a From picked by hand is a single day, sent as that day', (
    tester,
  ) async {
    final _FakePaymentsRepository repo = _FakePaymentsRepository();
    await _pump(tester, repo);

    await tester.tap(find.byKey(const ValueKey<String>('collection-from')));
    await tester.pumpAndSettle();
    // The first of the month is always on the calendar, and unique on it.
    await tester.tap(find.text('1').first);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final DateTime today = todayInOrgTimezone();
    expect(repo.calls.last.on, DateTime.utc(today.year, today.month, 1));
    expect(repo.calls.last.to, isNull);
  });

  testWidgets('a range still shows the sheet the console would', (
    tester,
  ) async {
    final _FakePaymentsRepository repo = _FakePaymentsRepository(
      rows: <DailyCollectionRow>[
        const DailyCollectionRow(
          branchId: 'branch-1',
          branchName: 'Thamel',
          staffId: 'staff-1',
          staffName: 'Sita',
          method: PaymentMethod.cash,
          kind: PaymentKind.payment,
          txnCount: 3,
          amountPaisa: 450000,
        ),
      ],
    );
    await _pump(tester, repo);
    await tester.tap(
      find.byKey(const ValueKey<String>('collection-chip-last7')),
    );
    await tester.pumpAndSettle();

    // The window's rows are summed in one sheet.
    expect(find.text('NPR 4,500'), findsWidgets);
  });
}
