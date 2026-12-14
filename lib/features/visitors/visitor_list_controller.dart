// The visitor log's read side.
//
// Two notifiers rather than one: the filter is state a person edits (a filter
// menu, a search field, a branch switch), and the page of rows is state the
// database owns. Keeping them apart means changing a filter re-runs the query
// from page one -- which is the only correct behaviour, because page 3 of the
// old filter has nothing to do with page 3 of the new one -- while scrolling
// appends without disturbing the filter.
//
// Widgets call controllers; controllers call repositories (PLANNING.md §6).
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:logfitness_flutter/data/visitors/visitor.dart';
import 'package:logfitness_flutter/data/visitors/visitor_booking.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/data/visitors/visitors_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

part 'visitor_list_controller.g.dart';

/// The filter the log is currently showing.
///
/// Defaults to the callbacks the desk still owes -- `open` is
/// `new` + `contacted`, matching the `visitors_open_idx` partial index
/// upstream. A log opens on the work, not on the archive.
@riverpod
class VisitorFilter extends _$VisitorFilter {
  @override
  VisitorListFilter build() =>
      const VisitorListFilter(status: VisitorStatusFilter.open);

  void setStatus(VisitorStatusFilter? status) {
    state = _copy(status: status, clearStatus: status == null);
  }

  void setKind(VisitorKind? kind) {
    state = _copy(kind: kind, clearKind: kind == null);
  }

  /// [kVisitorSourceApp] narrows the log to bookings made in the members' app,
  /// listed soonest day first; `null` is every source.
  void setSource(String? source) {
    state = _copy(source: source, clearSource: source == null);
  }

  void setSort(VisitorSort sort) {
    state = _copy(sort: sort);
  }

  void setQuery(String? query) {
    final trimmed = query?.trim();
    final next = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    if (next == state.query) return;
    state = _copy(query: next, clearQuery: next == null);
  }

  /// Set from the shell's branch scope. A null list means "every branch RLS
  /// allows"; an empty list is a real filter matching nothing, so the caller
  /// must not conflate the two.
  void setBranchIds(List<String>? branchIds) {
    state = _copy(branchIds: branchIds, clearBranchIds: branchIds == null);
  }

  void setVisitedRange({DateTime? from, DateTime? to}) {
    state = _copy(
      visitedFrom: from,
      visitedTo: to,
      clearVisitedFrom: from == null,
      clearVisitedTo: to == null,
    );
  }

  void clear() {
    state = const VisitorListFilter(status: VisitorStatusFilter.open);
  }

  VisitorListFilter _copy({
    List<String>? branchIds,
    VisitorStatusFilter? status,
    VisitorKind? kind,
    String? source,
    String? query,
    DateTime? visitedFrom,
    DateTime? visitedTo,
    VisitorSort? sort,
    bool clearBranchIds = false,
    bool clearStatus = false,
    bool clearKind = false,
    bool clearSource = false,
    bool clearQuery = false,
    bool clearVisitedFrom = false,
    bool clearVisitedTo = false,
  }) {
    return VisitorListFilter(
      branchIds: clearBranchIds ? null : (branchIds ?? state.branchIds),
      status: clearStatus ? null : (status ?? state.status),
      kind: clearKind ? null : (kind ?? state.kind),
      source: clearSource ? null : (source ?? state.source),
      query: clearQuery ? null : (query ?? state.query),
      visitedFrom: clearVisitedFrom ? null : (visitedFrom ?? state.visitedFrom),
      visitedTo: clearVisitedTo ? null : (visitedTo ?? state.visitedTo),
      sort: sort ?? state.sort,
      pageSize: state.pageSize,
    );
  }
}

/// What the log screen renders: the rows loaded so far, and whether asking
/// for more is worth doing.
class VisitorListState {
  const VisitorListState({
    required this.rows,
    required this.total,
    required this.page,
    required this.hasMore,
    this.hints = const <String, AppBookingHint>{},
    this.loadingMore = false,
    this.appendFailure,
  });

  final List<Visitor> rows;

  /// Staff-only notes on the app bookings among [rows], by visitor id: is the
  /// number a member's, has the person been in before. Other rows have no
  /// entry. Empty when the lookup failed -- a courtesy, never the work.
  final Map<String, AppBookingHint> hints;

  /// The count the database reports for the whole filter, not the number
  /// loaded. "12 of 87 walk-ins" needs both.
  final int total;

  final int page;
  final bool hasMore;

  /// True while a `loadMore` is in flight. Distinct from the notifier's own
  /// `AsyncValue.loading`, which means the *first* page is loading: a spinner
  /// at the bottom of a list is a different thing from an empty screen.
  final bool loadingMore;

  /// Set when fetching the *next* page failed. The rows already on screen
  /// stay -- blanking a list someone is reading because page four timed out
  /// is a worse answer than leaving it and saying so. The screen shows this
  /// as a snackbar and a retry on the footer, then clears it.
  final AppFailure? appendFailure;

  VisitorListState copyWith({
    List<Visitor>? rows,
    int? total,
    int? page,
    bool? hasMore,
    Map<String, AppBookingHint>? hints,
    bool? loadingMore,
    AppFailure? appendFailure,
    bool clearAppendFailure = false,
  }) {
    return VisitorListState(
      rows: rows ?? this.rows,
      total: total ?? this.total,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      hints: hints ?? this.hints,
      loadingMore: loadingMore ?? this.loadingMore,
      appendFailure: clearAppendFailure
          ? null
          : (appendFailure ?? this.appendFailure),
    );
  }
}

@riverpod
class VisitorList extends _$VisitorList {
  /// Which read of page one this is, so a [loadMore] can tell that the list it
  /// was appending to has since been thrown away and re-read.
  int _generation = 0;

  @override
  Future<VisitorListState> build() async {
    _generation++;
    // Watching the filter is what makes an edit re-query from page one.
    final filter = ref.watch(visitorFilterProvider);
    final repository = ref.read(visitorsRepositoryProvider);
    final page = await repository.listVisitors(filter);

    return VisitorListState(
      rows: page.rows,
      total: page.total,
      page: page.page,
      hasMore: page.hasMore,
      hints: await _hintsFor(repository, page.rows),
    );
  }

  /// Appends the next page. Does nothing when there is no more to fetch or a
  /// fetch is already in flight, so a fling at the bottom of the list cannot
  /// queue five identical requests.
  Future<void> loadMore() async {
    final current = state.value;
    // `isLoading`: the rows on screen are the last filter's while a new one is
    // being answered, and a page appended to them would belong to neither.
    if (state.isLoading ||
        current == null ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }

    state = AsyncValue<VisitorListState>.data(
      current.copyWith(loadingMore: true, clearAppendFailure: true),
    );

    final filter = ref.read(visitorFilterProvider);
    final next = VisitorListFilter(
      branchIds: filter.branchIds,
      status: filter.status,
      kind: filter.kind,
      source: filter.source,
      query: filter.query,
      visitedFrom: filter.visitedFrom,
      visitedTo: filter.visitedTo,
      sort: filter.sort,
      page: current.page + 1,
      pageSize: filter.pageSize,
    );

    final generation = _generation;
    // The filter or branch moved on, the list was re-read, or the screen is
    // gone: the page belongs to a list that no longer exists.
    bool stale() => !ref.mounted || generation != _generation;
    try {
      final repository = ref.read(visitorsRepositoryProvider);
      final page = await repository.listVisitors(next);
      final hints = await _hintsFor(repository, page.rows);
      if (stale()) return;
      state = AsyncValue<VisitorListState>.data(
        VisitorListState(
          rows: <Visitor>[...current.rows, ...page.rows],
          total: page.total,
          page: page.page,
          hasMore: page.hasMore,
          hints: <String, AppBookingHint>{...current.hints, ...hints},
        ),
      );
    } catch (error, stackTrace) {
      if (stale()) return;
      // A failed *append* must not blank the rows already on screen, so this
      // stays a data state and carries the failure in it. The failure still
      // has to reach the person: the screen reads `appendFailure` and shows
      // it, because a silently truncated list is indistinguishable from a
      // list that has ended.
      state = AsyncValue<VisitorListState>.data(
        current.copyWith(
          loadingMore: false,
          appendFailure: mapError(error, stackTrace),
        ),
      );
    }
  }

  /// Re-reads from page one, keeping the filter. Used after a write and by
  /// pull-to-refresh.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// The poll's re-read: the first page, swapped in without a loading state.
  ///
  /// [refresh] puts the whole screen back on a spinner, which is right after a
  /// tap and wrong on a timer -- a desk reading the list would lose their place
  /// every 45 seconds. So this fetches off to the side and replaces the rows
  /// only if the screen is still looking at what it started from.
  ///
  /// It does nothing once the person has scrolled on to a later page (the swap
  /// would throw their loaded pages away), while a page is loading, or while the
  /// first page has not arrived. A poll that fails is not news: the rows on
  /// screen stay, and the next tick or a pull-to-refresh tries again.
  Future<void> reloadQuietly() async {
    final current = state.value;
    if (state.isLoading ||
        current == null ||
        current.page != 1 ||
        current.loadingMore) {
      return;
    }

    final filter = ref.read(visitorFilterProvider);
    try {
      final repository = ref.read(visitorsRepositoryProvider);
      final page = await repository.listVisitors(filter);
      final hints = await _hintsFor(repository, page.rows);

      // The filter changed, a write refreshed the list, or the person scrolled
      // on while this was in flight: what came back is an answer to a question
      // nobody is asking any more.
      final stillCurrent =
          identical(state.value, current) &&
          identical(ref.read(visitorFilterProvider), filter);
      if (!stillCurrent) {
        return;
      }
      state = AsyncValue<VisitorListState>.data(
        VisitorListState(
          rows: page.rows,
          total: page.total,
          page: page.page,
          hasMore: page.hasMore,
          hints: hints,
        ),
      );
    } catch (_) {
      // See above.
    }
  }
}

/// Hints for the app bookings on a page, or nothing at all when it has none --
/// most logs are walk-ins only, and there is nothing to look up for them.
Future<Map<String, AppBookingHint>> _hintsFor(
  VisitorsRepository repository,
  List<Visitor> rows,
) async {
  if (!rows.any((Visitor row) => row.isAppBooking)) {
    return const <String, AppBookingHint>{};
  }
  return repository.listAppBookingHints(rows);
}

/// How often the log looks for new app bookings while it is open.
///
/// Polling, not realtime: this app uses realtime nowhere, and a booking made in
/// the members' app should reach a desk that already has the log open. The
/// console's fallback interval. A provider rather than a constant so a test can
/// shrink it.
@riverpod
Duration visitorPollInterval(Ref ref) => const Duration(seconds: 45);

/// How many app bookings nobody has acted on yet -- `source = 'app'` and
/// `status = 'new'` -- for the Visitors badge. Mirrors `countNewAppBookings` in
/// the console.
///
/// Scoped by the shell's branch selection, so the number agrees with the list
/// it points at. Auto-disposed and re-read when the scope changes; anything
/// that writes a visitor invalidates it (`VisitorActions`), because arriving,
/// following up and marking not-joining all take a booking out of `new`.
///
/// Shown on the "From app" entry of the log's filter menu. The side menu's per-
/// destination badge hook reads this same provider when it lands.
@riverpod
Future<int> newAppBookingsCount(Ref ref) {
  final BranchScope scope = ref.watch(branchScopeProvider);
  return ref
      .read(visitorsRepositoryProvider)
      .countNewAppBookings(scope.effectiveBranchIds);
}
