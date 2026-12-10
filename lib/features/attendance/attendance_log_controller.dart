// The attendance log's read side, shared by Check-in's History and a member's
// Attendance tab.
//
// Both are the same question -- "which check-ins match this filter, newest
// first, and how many are there in all?" -- so they share one paged read. It
// pages by keyset (`AttendanceCursor`): a screen showing today is a live list,
// and an offset would repeat rows at every seam as new check-ins land above
// the reader.
//
// Declared with manual providers rather than `@riverpod`, like
// `check_in_controller.dart`, to stay out of the codegen graph.
//
// Widgets call controllers; controllers call repositories (PLANNING.md §6).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/attendance/attendance_detail.dart';
import 'package:logfitness_flutter/data/attendance/attendance_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';

/// What to list: a member's visits, or a branch's over a window of days.
///
/// A value class, because a Riverpod family keyed on a `List<String>` would
/// rebuild forever -- two equal lists are different objects.
@immutable
class AttendanceLogFilter {
  const AttendanceLogFilter({
    this.memberId,
    this.branchIds,
    this.on,
    this.to,
    this.pageSize = 50,
  });

  /// Only this member's visits (the Attendance tab).
  final String? memberId;

  /// `BranchScope.effectiveBranchIds` -- a filter, never a permission. Null
  /// means "do not filter, let RLS bound it".
  final List<String>? branchIds;

  /// The gym's own calendar day, or the first day of a window. Null: no day
  /// filter, which is the member's whole history.
  final DateTime? on;

  /// The last day of the window, inclusive. Null or equal to [on]: one day.
  final DateTime? to;

  final int pageSize;

  @override
  bool operator ==(Object other) =>
      other is AttendanceLogFilter &&
      other.memberId == memberId &&
      listEquals(other.branchIds, branchIds) &&
      other.on == on &&
      other.to == to &&
      other.pageSize == pageSize;

  @override
  int get hashCode => Object.hash(
    memberId,
    branchIds == null ? null : Object.hashAll(branchIds!),
    on,
    to,
    pageSize,
  );
}

/// What the screen renders: the rows loaded so far, and the true number there
/// are.
class AttendanceLogState {
  const AttendanceLogState({
    required this.rows,
    required this.total,
    required this.hasMore,
    this.next,
    this.loadingMore = false,
    this.appendFailure,
  });

  final List<AttendanceDetail> rows;

  /// How many visits match the filter in all. Read once, with the first page,
  /// and kept: "Showing 50 of 183" needs both numbers.
  final int total;

  final bool hasMore;

  /// Where the next page starts. Null when [hasMore] is false.
  final AttendanceCursor? next;

  /// True while a [AttendanceLog.loadMore] is in flight. Distinct from the
  /// notifier's own `AsyncValue.loading`, which means the *first* page.
  final bool loadingMore;

  /// Set when fetching the *next* page failed. The rows on screen stay --
  /// blanking a list someone is reading because page four timed out is a worse
  /// answer than leaving it and saying so.
  final AppFailure? appendFailure;

  AttendanceLogState copyWith({
    bool? loadingMore,
    AppFailure? appendFailure,
    bool clearAppendFailure = false,
  }) {
    return AttendanceLogState(
      rows: rows,
      total: total,
      hasMore: hasMore,
      next: next,
      loadingMore: loadingMore ?? this.loadingMore,
      appendFailure: clearAppendFailure
          ? null
          : (appendFailure ?? this.appendFailure),
    );
  }
}

class AttendanceLog extends AsyncNotifier<AttendanceLogState> {
  AttendanceLog(this.filter);

  final AttendanceLogFilter filter;

  Future<AttendanceLogResult> _fetch({AttendanceCursor? after}) {
    return ref
        .read(attendanceRepositoryProvider)
        .listAttendance(
          memberId: filter.memberId,
          branchIds: filter.branchIds,
          on: filter.on,
          to: filter.to,
          after: after,
          pageSize: filter.pageSize,
        );
  }

  @override
  Future<AttendanceLogState> build() async {
    final AttendanceLogResult page = await _fetch();
    return AttendanceLogState(
      rows: page.rows,
      total: page.total ?? page.rows.length,
      hasMore: page.hasMore,
      next: page.next,
    );
  }

  /// Appends the next page. Does nothing when there is no more to fetch or a
  /// fetch is already in flight, so a fling at the bottom of the list cannot
  /// queue five identical requests.
  Future<void> loadMore() async {
    final AttendanceLogState? current = state.value;
    final AttendanceCursor? cursor = current?.next;
    if (current == null || !current.hasMore || current.loadingMore) {
      return;
    }
    if (cursor == null) {
      return;
    }

    state = AsyncData<AttendanceLogState>(
      current.copyWith(loadingMore: true, clearAppendFailure: true),
    );

    try {
      final AttendanceLogResult page = await _fetch(after: cursor);
      // The filter's own screen may have gone while the page was in flight.
      if (!ref.mounted) {
        return;
      }
      state = AsyncData<AttendanceLogState>(
        AttendanceLogState(
          rows: <AttendanceDetail>[...current.rows, ...page.rows],
          total: current.total,
          hasMore: page.hasMore,
          next: page.next,
        ),
      );
    } catch (error, stackTrace) {
      if (!ref.mounted) {
        return;
      }
      // A failed *append* must not blank the rows already on screen, so this
      // stays a data state and carries the failure in it. The failure still
      // has to reach the person: the screen reads `appendFailure` and shows
      // it, because a silently truncated list is indistinguishable from a
      // list that has ended.
      state = AsyncData<AttendanceLogState>(
        current.copyWith(
          loadingMore: false,
          appendFailure: mapError(error, stackTrace),
        ),
      );
    }
  }

  /// Re-reads from the newest, keeping the filter. For pull-to-refresh.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

/// One paged log per filter. Disposed with its screen: a member's visits are
/// not worth keeping warm, and a stale list on reopening is worse than a
/// spinner.
final attendanceLogProvider = AsyncNotifierProvider.autoDispose
    .family<AttendanceLog, AttendanceLogState, AttendanceLogFilter>(
      AttendanceLog.new,
    );
