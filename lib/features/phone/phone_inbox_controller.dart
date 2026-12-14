// The Phone screen's three lists: conversations, calls and opt-outs.
//
// Widgets call controllers; controllers call repositories (PLANNING.md §6).
//
// Every list has a `refresh()` that is NOT `ref.invalidate`. Invalidating a
// provider puts it back into `AsyncLoading`, and `AsyncValueView` renders that
// as a spinner in place of the list -- fine for a first load, wrong for a 45 s
// poll that would blank the list somebody is reading, once every 45 s. So a
// refresh swaps in the new rows when they arrive and, if the read fails, leaves
// the old ones standing and hands the failure back to the caller: a pull to
// refresh shows it, a poll leaves it for the next tick. Nothing is swallowed;
// the failure is the return value.
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';

part 'phone_inbox_controller.g.dart';

/// How many conversations one read asks for. Fewer back means they are all
/// here, and the box can filter them itself.
const int kPhoneConversationLimit = 50;

/// `phone_conversations`' own search, over rows already loaded: part of the
/// number by its digits, or part of the member's or walk-in's name.
List<PhoneConversation> filterConversations(
  List<PhoneConversation> rows,
  String search,
) {
  final String term = search.trim().toLowerCase();
  if (term.isEmpty) return rows;
  final String digits = term.replaceAll(RegExp('[^0-9]'), '');
  return <PhoneConversation>[
    for (final PhoneConversation row in rows)
      if ((digits.isNotEmpty && row.msisdn.contains(digits)) ||
          (row.memberName?.toLowerCase().contains(term) ?? false) ||
          (row.visitorName?.toLowerCase().contains(term) ?? false))
        row,
  ];
}

/// How many calls a page of the log holds. The console's `CALLS_PAGE_SIZE`.
const int kPhoneCallsPageSize = 50;

// ----------------------------------------------------------------------------
// conversations
// ----------------------------------------------------------------------------

/// What the conversation list is searched for -- a name or part of a number.
/// Empty is no search.
///
/// Auto-disposed, so it lives exactly as long as something watches it. The
/// inbox screen watches it for its whole life (see `PhoneInboxScreen.build`),
/// not just while the Messages tab is selected: the search box belongs to the
/// screen and survives a switch to Calls, so the search it holds must too, or
/// the box says "anjali" over a list that is no longer filtered.
@riverpod
class PhoneSearch extends _$PhoneSearch {
  @override
  String build() => '';

  void set(String value) => state = value.trim();
}

@riverpod
class PhoneConversations extends _$PhoneConversations {
  @override
  Future<List<PhoneConversation>> build() {
    // Watching the search is what makes typing one re-query, and what makes the
    // old search's rows go rather than linger under the new one.
    final String search = ref.watch(phoneSearchProvider);
    return ref
        .watch(phoneRepositoryProvider)
        .phoneConversations(search: search, limit: kPhoneConversationLimit);
  }

  /// Re-reads the list. Returns the failure, or null on success.
  Future<AppFailure?> refresh() async {
    final String search = ref.read(phoneSearchProvider);
    try {
      final List<PhoneConversation> rows = await ref
          .read(phoneRepositoryProvider)
          .phoneConversations(search: search, limit: kPhoneConversationLimit);
      // A reply that arrives after the search moved on belongs to a list that
      // is no longer on screen.
      if (!ref.mounted || ref.read(phoneSearchProvider) != search) return null;
      state = AsyncValue<List<PhoneConversation>>.data(rows);
      return null;
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      // Nothing on screen to protect: the first load is still the first load,
      // and an error state is the honest answer.
      if (ref.mounted && !state.hasValue) {
        state = AsyncValue<List<PhoneConversation>>.error(failure, stackTrace);
      }
      return failure;
    }
  }
}

// ----------------------------------------------------------------------------
// calls
// ----------------------------------------------------------------------------

/// The call log as loaded so far.
class PhoneCallsState {
  const PhoneCallsState({
    required this.rows,
    required this.total,
    required this.page,
    required this.hasMore,
    required this.freshIds,
    this.loadingMore = false,
    this.appendFailure,
  });

  final List<SimCall> rows;

  /// Calls in the whole log, not the number loaded.
  final int total;

  /// Pages loaded, as pages of [kPhoneCallsPageSize].
  final int page;
  final bool hasMore;

  /// The calls that were unseen when this screen first showed them.
  ///
  /// Opening the tab marks every call seen, and the console remembers which
  /// were new when the page opened so they stay highlighted until the reader
  /// leaves ("so the calls that were new when the page opened are remembered
  /// here"). A call is new if it is in here or the server still has it unseen.
  final Set<String> freshIds;

  final bool loadingMore;

  /// Set when the next page could not be read. The rows already on screen stay;
  /// the screen says so and offers a retry.
  final AppFailure? appendFailure;

  bool isNew(SimCall call) => freshIds.contains(call.id) || call.seenAt == null;

  PhoneCallsState copyWith({
    List<SimCall>? rows,
    int? total,
    int? page,
    bool? hasMore,
    Set<String>? freshIds,
    bool? loadingMore,
    AppFailure? appendFailure,
    bool clearAppendFailure = false,
  }) {
    return PhoneCallsState(
      rows: rows ?? this.rows,
      total: total ?? this.total,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      freshIds: freshIds ?? this.freshIds,
      loadingMore: loadingMore ?? this.loadingMore,
      appendFailure: clearAppendFailure
          ? null
          : (appendFailure ?? this.appendFailure),
    );
  }
}

@riverpod
class PhoneCalls extends _$PhoneCalls {
  bool _marking = false;

  @override
  Future<PhoneCallsState> build() async {
    // Opening the tab is seeing every call on it. Listening to itself rather
    // than calling from `build` is what makes this run after the state is set,
    // and again for a call that rings while the tab is open.
    listenSelf((
      AsyncValue<PhoneCallsState>? previous,
      AsyncValue<PhoneCallsState> next,
    ) {
      final PhoneCallsState? loaded = next.value;
      if (loaded != null && loaded.rows.any((SimCall c) => c.seenAt == null)) {
        _markSeen();
      }
    });

    final SimCallPage page = await ref
        .read(phoneRepositoryProvider)
        .listSimCalls(pageSize: kPhoneCallsPageSize);
    return PhoneCallsState(
      rows: page.rows,
      total: page.total,
      page: 1,
      hasMore: page.hasMore,
      freshIds: _unseen(page.rows),
    );
  }

  static Set<String> _unseen(Iterable<SimCall> rows) => <String>{
    for (final SimCall call in rows)
      if (call.seenAt == null) call.id,
  };

  /// Re-reads everything loaded so far in one request, so a reader who has
  /// scrolled three pages down keeps three pages. Returns the failure, or null.
  Future<AppFailure?> refresh() async {
    final PhoneCallsState? current = state.value;
    final int pagesLoaded = current?.page ?? 1;
    try {
      final SimCallPage page = await ref
          .read(phoneRepositoryProvider)
          .listSimCalls(pageSize: kPhoneCallsPageSize * pagesLoaded);
      if (!ref.mounted) return null;
      final PhoneCallsState? latest = state.value;
      state = AsyncValue<PhoneCallsState>.data(
        PhoneCallsState(
          rows: page.rows,
          total: page.total,
          page: pagesLoaded,
          hasMore: page.rows.length < page.total,
          freshIds: <String>{...?latest?.freshIds, ..._unseen(page.rows)},
          // A page fetch may be in flight; its guard and its failure are not
          // this refresh's to reset, or a second fetch of the same page could
          // start and append its rows twice.
          loadingMore: latest?.loadingMore ?? false,
          appendFailure: latest?.appendFailure,
        ),
      );
      return null;
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      if (ref.mounted && !state.hasValue) {
        state = AsyncValue<PhoneCallsState>.error(failure, stackTrace);
      }
      return failure;
    }
  }

  /// Appends the next page. Does nothing when there is no more or a fetch is
  /// already running, so a fling at the bottom cannot queue five of them.
  Future<void> loadMore() async {
    final PhoneCallsState? current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;

    state = AsyncValue<PhoneCallsState>.data(
      current.copyWith(loadingMore: true, clearAppendFailure: true),
    );
    try {
      final SimCallPage page = await ref
          .read(phoneRepositoryProvider)
          .listSimCalls(page: current.page + 1, pageSize: kPhoneCallsPageSize);
      if (!ref.mounted) return;
      final PhoneCallsState latest = state.value ?? current;
      state = AsyncValue<PhoneCallsState>.data(
        latest.copyWith(
          rows: <SimCall>[...latest.rows, ...page.rows],
          total: page.total,
          page: page.page,
          hasMore: page.hasMore,
          freshIds: <String>{...latest.freshIds, ..._unseen(page.rows)},
          loadingMore: false,
        ),
      );
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      // A failed append must not blank rows somebody is reading.
      state = AsyncValue<PhoneCallsState>.data(
        (state.value ?? current).copyWith(
          loadingMore: false,
          appendFailure: mapError(error, stackTrace),
        ),
      );
    }
  }

  /// Marks every call seen and moves the badge.
  ///
  /// The one write in this file that is allowed to fail quietly, and the console
  /// says why (`markCallsSeen`): "A failed mark leaves the dot on; nothing the
  /// reader needs to act on." It is a courtesy after a read that the same RLS
  /// rule just allowed, so a refusal here would already have been shown by the
  /// read. The next load tries again.
  Future<void> _markSeen() async {
    if (_marking) return;
    _marking = true;
    try {
      await ref.read(phoneRepositoryProvider).phoneMarkCallsSeen();
    } catch (_) {
      _marking = false;
      return;
    }
    _marking = false;
    if (!ref.mounted) return;

    final PhoneCallsState? current = state.value;
    if (current != null) {
      final DateTime now = DateTime.now().toUtc();
      state = AsyncValue<PhoneCallsState>.data(
        current.copyWith(
          rows: <SimCall>[
            for (final SimCall call in current.rows)
              call.seenAt == null ? call.copyWith(seenAt: now) : call,
          ],
        ),
      );
    }
    ref.invalidate(phoneUnreadProvider);
  }
}

// ----------------------------------------------------------------------------
// opt-outs
// ----------------------------------------------------------------------------

@riverpod
class PhoneOptOuts extends _$PhoneOptOuts {
  @override
  Future<List<SmsOptOut>> build() {
    return ref.watch(phoneRepositoryProvider).listSmsOptOuts();
  }

  /// Re-reads the list. Returns the failure, or null on success.
  Future<AppFailure?> refresh() async {
    try {
      final List<SmsOptOut> rows = await ref
          .read(phoneRepositoryProvider)
          .listSmsOptOuts();
      if (!ref.mounted) return null;
      state = AsyncValue<List<SmsOptOut>>.data(rows);
      return null;
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      if (ref.mounted && !state.hasValue) {
        state = AsyncValue<List<SmsOptOut>>.error(failure, stackTrace);
      }
      return failure;
    }
  }
}
