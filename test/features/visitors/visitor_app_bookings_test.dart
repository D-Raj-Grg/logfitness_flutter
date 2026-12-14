// The visitor controllers, for visits booked in the members' app: the "From
// app" filter, the hints that ride with the rows, the count behind the badge,
// and Arrived.
//
// No network, no real Supabase client: a fake repository, as everywhere else.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/visitors/visitor.dart';
import 'package:logfitness_flutter/data/visitors/visitor_booking.dart';
import 'package:logfitness_flutter/data/visitors/visitors_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/visitors/visitor_actions_controller.dart';
import 'package:logfitness_flutter/features/visitors/visitor_list_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_booking_fakes.dart';

void main() {
  late FakeBookingsRepository repository;
  late ProviderContainer container;

  ProviderContainer makeContainer({BranchScope? scope}) => ProviderContainer(
        // Untyped literal on purpose: `Override` is not exported by
        // flutter_riverpod 3.1.0 (TASKS.md, Discovered, 2026-09-05).
        overrides: [
          visitorsRepositoryProvider.overrideWithValue(repository),
          branchScopeProvider.overrideWithValue(
            scope ??
                const BranchScope(
                  options: <String>['branch-1'],
                  selectedBranchId: null,
                  isOrgWide: false,
                ),
          ),
        ],
      );

  setUp(() {
    repository = FakeBookingsRepository(
      rows: <Visitor>[bookingVisitor(), bookingVisitor(id: 'v-2')],
    );
    container = makeContainer();
  });

  tearDown(() => container.dispose());

  group('the From app filter', () {
    test('is off until asked for, and clears back to every source', () {
      final notifier = container.read(visitorFilterProvider.notifier);
      expect(container.read(visitorFilterProvider).source, isNull);

      notifier.setSource(kVisitorSourceApp);
      expect(container.read(visitorFilterProvider).source, kVisitorSourceApp);

      notifier.setSource(null);
      expect(container.read(visitorFilterProvider).source, isNull);
    });

    test('changing it re-queries from page one with the source', () async {
      await container.read(visitorListProvider.future);
      container.read(visitorFilterProvider.notifier).setSource(kVisitorSourceApp);
      await container.read(visitorListProvider.future);

      expect(repository.listCalls.last.source, kVisitorSourceApp);
      expect(repository.listCalls.last.page, 1);
    });

    test('survives the other filters changing', () {
      final notifier = container.read(visitorFilterProvider.notifier);
      notifier.setSource(kVisitorSourceApp);
      notifier.setQuery('9812');
      notifier.setStatus(null);

      expect(container.read(visitorFilterProvider).source, kVisitorSourceApp);
    });

    test('is dropped by clear, like every other narrowing', () {
      final notifier = container.read(visitorFilterProvider.notifier);
      notifier.setSource(kVisitorSourceApp);
      notifier.clear();

      expect(container.read(visitorFilterProvider).source, isNull);
    });

    test('loadMore asks for the next page of the same source', () async {
      final paged = _PagedRepository();
      container.dispose();
      repository = paged;
      container = makeContainer();
      container.read(visitorFilterProvider.notifier).setSource(kVisitorSourceApp);

      await container.read(visitorListProvider.future);
      await container.read(visitorListProvider.notifier).loadMore();

      expect(paged.listCalls.map((f) => f.page), <int>[1, 2]);
      expect(
        paged.listCalls.map((f) => f.source),
        <String?>[kVisitorSourceApp, kVisitorSourceApp],
      );
    });
  });

  group('hints', () {
    test('ride with the rows they describe', () async {
      repository.hints = <String, AppBookingHint>{
        'v-1': const AppBookingHint(
          member: AppBookingMemberMatch(id: 'm-94', memberCode: 'M00094'),
          visitedBefore: true,
        ),
      };

      final state = await container.read(visitorListProvider.future);

      expect(state.hints['v-1']!.member!.memberCode, 'M00094');
      expect(state.hints['v-1']!.visitedBefore, isTrue);
      expect(state.hints.containsKey('v-2'), isFalse);
    });
  });

  group('newAppBookingsCount', () {
    test('asks for the bookings still new, inside the shell\'s branch scope',
        () async {
      repository.newBookings = 3;
      container.dispose();
      container = makeContainer(
        scope: const BranchScope(
          options: <String>['branch-1', 'branch-2'],
          selectedBranchId: 'branch-2',
          isOrgWide: false,
        ),
      );

      expect(await container.read(newAppBookingsCountProvider.future), 3);
      // The count agrees with the list it points at.
      expect(repository.countCalls.single, <String>['branch-2']);
    });

    test('an org-wide aggregate view is not narrowed by the client', () async {
      container.dispose();
      container = makeContainer(
        scope: const BranchScope(
          options: <String>[],
          selectedBranchId: null,
          isOrgWide: true,
        ),
      );

      await container.read(newAppBookingsCountProvider.future);

      // null = let RLS bound it; an explicit list would miss a new branch.
      expect(repository.countCalls.single, isNull);
    });
  });

  group('markArrived', () {
    test('calls mark_visitor_arrived, then re-reads the log and the count',
        () async {
      repository.newBookings = 2;
      await container.read(visitorListProvider.future);
      expect(await container.read(newAppBookingsCountProvider.future), 2);
      final listCalls = repository.listCalls.length;

      repository.newBookings = 1;
      final result =
          await container.read(visitorActionsProvider.notifier).markArrived('v-1');

      expect(result, isA<VisitorActionSucceeded>());
      expect(repository.arrivedCalls, <String>['v-1']);
      await container.read(visitorListProvider.future);
      expect(repository.listCalls.length, greaterThan(listCalls));
      // Arriving moves new to contacted, so the badge has to drop.
      expect(await container.read(newAppBookingsCountProvider.future), 1);
    });

    test('another branch: the sentence arrives as a refusal, and the row stays',
        () async {
      await container.read(visitorListProvider.future);
      final listCalls = repository.listCalls.length;
      repository.arrivedError = markVisitorArrivedFailure(
        const PostgrestException(
          message: 'You cannot change a visitor logged at another branch',
          code: '42501',
        ),
      );

      final result =
          await container.read(visitorActionsProvider.notifier).markArrived('v-1');

      expect(result, isA<VisitorActionFailed>());
      final failed = result as VisitorActionFailed;
      expect(failed.isRefusal, isTrue);
      expect(
        failed.failure.message,
        'You cannot change a visitor logged at another branch',
      );
      // Not optimistic: nothing was refreshed, nothing dropped.
      expect(repository.listCalls, hasLength(listCalls));
      expect(
        container.read(visitorListProvider).value!.rows.map((v) => v.id),
        <String>['v-1', 'v-2'],
      );
    });

    test('a visit not booked in the app: the sentence, verbatim', () async {
      await container.read(visitorListProvider.future);
      repository.arrivedError = markVisitorArrivedFailure(
        const PostgrestException(
          message: 'Only a visit booked in the app can be marked arrived',
          code: '23514',
        ),
      );

      final result =
          await container.read(visitorActionsProvider.notifier).markArrived('v-1');

      expect(
        (result as VisitorActionFailed).failure.message,
        'Only a visit booked in the app can be marked arrived',
      );
    });

    test('already arrived at another desk: the sentence, and the log is re-read',
        () async {
      await container.read(visitorListProvider.future);
      final listCalls = repository.listCalls.length;
      repository.arrivedError = markVisitorArrivedFailure(
        const PostgrestException(
          message: 'That visitor has already been marked arrived',
          code: '23514',
        ),
      );

      final result =
          await container.read(visitorActionsProvider.notifier).markArrived('v-1');

      expect(
        (result as VisitorActionFailed).failure.message,
        'That visitor has already been marked arrived',
      );
      // The screen was stale, which is what the sentence says; re-reading is
      // what makes it true to look at.
      expect(repository.listCalls.length, greaterThan(listCalls));
    });

    test('a double tap is one write', () async {
      await container.read(visitorListProvider.future);
      final notifier = container.read(visitorActionsProvider.notifier);

      final first = notifier.markArrived('v-1');
      final second = await notifier.markArrived('v-1');
      await first;

      expect(repository.arrivedCalls, hasLength(1));
      expect(
        (second as VisitorActionFailed).failure.kind,
        FailureKind.invalid,
      );
    });
  });

  group('reloadQuietly', () {
    test('swaps in a new booking without ever showing a loading state',
        () async {
      await container.read(visitorListProvider.future);
      final seen = <bool>[];
      container.listen(
        visitorListProvider,
        (_, next) => seen.add(next.isLoading),
      );

      repository.rows = <Visitor>[...repository.rows, bookingVisitor(id: 'v-3')];
      await container.read(visitorListProvider.notifier).reloadQuietly();

      expect(
        container.read(visitorListProvider).value!.rows.map((v) => v.id),
        <String>['v-1', 'v-2', 'v-3'],
      );
      expect(seen.contains(true), isFalse);
    });

    test('leaves a list the person has paged into alone', () async {
      final paged = _PagedRepository();
      container.dispose();
      repository = paged;
      container = makeContainer();
      await container.read(visitorListProvider.future);
      await container.read(visitorListProvider.notifier).loadMore();
      final calls = paged.listCalls.length;

      await container.read(visitorListProvider.notifier).reloadQuietly();

      // Swapping page one in would throw the loaded pages away.
      expect(paged.listCalls, hasLength(calls));
      expect(container.read(visitorListProvider).value!.rows, hasLength(2));
    });
  });
}

/// Two pages of one row each, so `hasMore` is true after the first.
class _PagedRepository extends FakeBookingsRepository {
  @override
  Future<VisitorPage> listVisitors(VisitorListFilter filter) async {
    listCalls.add(filter);
    return VisitorPage(
      rows: <Visitor>[bookingVisitor(id: 'v-${filter.page}')],
      total: 2,
      page: filter.page,
      pageSize: 1,
    );
  }
}
