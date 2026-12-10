// The visitor log.
//
// The screen answers one question a counter actually asks: who walked in that
// I still owe a call, and what is their number. So it opens on "Needs a call"
// rather than on the whole log, the phone sits on every row, and dialling is
// one tap from the list.
//
// Visits booked in the members' app are in this log too, marked "App" and
// carrying the day they WANT to come. "From app" in the filter menu narrows the
// log to them, soonest first, with the count of the ones nobody has acted on yet; the
// desk taps Arrived when the person walks in. While the log is open it looks
// for new bookings every 45 seconds, and again when the app comes back to the
// foreground.
//
// A widget that builds a PostgREST query is a review failure (PLANNING.md §6):
// everything here goes through the controllers in this folder.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/visitors/visitor.dart';
import 'package:logfitness_flutter/data/visitors/visitors_repository.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/list_filter_menu.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/notifications/member_message_sheet.dart';
import 'package:logfitness_flutter/features/notifications/send_message_controller.dart';
import 'package:logfitness_flutter/features/notifications/visitor_message_sheet.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/visitors/visitor_actions_controller.dart';
import 'package:logfitness_flutter/features/visitors/visitor_form_screen.dart';
import 'package:logfitness_flutter/features/visitors/visitor_detail_screen.dart';
import 'package:logfitness_flutter/features/visitors/visitor_list_controller.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_dial.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_labels.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_tile.dart';

/// Maps a menu entry to the repository filter it stands for. `all` is the absence
/// of a status filter rather than a status of its own.
VisitorStatusFilter? _filterFor(VisitorStatusFilterName name) => switch (name) {
  VisitorStatusFilterName.open => VisitorStatusFilter.open,
  VisitorStatusFilterName.isNew => VisitorStatusFilter.isNew,
  VisitorStatusFilterName.contacted => VisitorStatusFilter.contacted,
  VisitorStatusFilterName.converted => VisitorStatusFilter.converted,
  VisitorStatusFilterName.lost => VisitorStatusFilter.lost,
  VisitorStatusFilterName.all => null,
};

/// What a sort is called. The log's own order depends on the source filter.
String _sortLabel(VisitorSort sort, String? source) => switch (sort) {
  VisitorSort.standard =>
    source == kVisitorSourceApp ? 'Soonest first' : 'Newest first',
  VisitorSort.oldest => 'Oldest first',
  VisitorSort.name => 'Name',
};

class VisitorLogScreen extends ConsumerStatefulWidget {
  const VisitorLogScreen({super.key});

  @override
  ConsumerState<VisitorLogScreen> createState() => _VisitorLogScreenState();
}

class _VisitorLogScreenState extends ConsumerState<VisitorLogScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();

  Timer? _poll;

  /// The phone's answer to a browser tab regaining focus: whatever is on
  /// screen was painted before the phone went into a pocket. The poll also
  /// pauses while backgrounded, so a pocket costs no queries.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!mounted) {
          return;
        }
        _startPolling();
        _pollOnce();
      },
      onInactive: _stopPolling,
    );
    _startPolling();
  }

  @override
  void dispose() {
    _stopPolling();
    _lifecycle.dispose();
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    _search.dispose();
    super.dispose();
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(
      ref.read(visitorPollIntervalProvider),
      (_) => _pollOnce(),
    );
  }

  void _stopPolling() {
    _poll?.cancel();
    _poll = null;
  }

  /// One look for new bookings: the list without a spinner, and the count on
  /// "From app".
  void _pollOnce() {
    if (!mounted) {
      return;
    }
    ref.invalidate(newAppBookingsCountProvider);
    unawaited(ref.read(visitorListProvider.notifier).reloadQuietly());
  }

  void _onScroll() {
    if (!_scroll.hasClients) {
      return;
    }
    final remaining =
        _scroll.position.maxScrollExtent - _scroll.position.pixels;
    // Fetch before the list actually ends, so a scroll does not stop dead
    // waiting for a round trip. `loadMore` is itself a no-op when there is
    // nothing more or a fetch is already running, so firing early is cheap.
    if (remaining < 400) {
      ref.read(visitorListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(branchScopeProvider);
    final filter = ref.watch(visitorFilterProvider);
    final listing = ref.watch(visitorListProvider);
    // UX only. `visitor_message_target` gates on {owner, manager, front_desk}
    // itself -- every role may log a walk-in, but a trainer may not text one --
    // and its refusal still reaches the screen if the action is reached
    // anyway (CLAUDE.md). `mark_visitor_arrived` draws the same line, so one
    // answer serves both, as the console's `canWorkCallbacks` does.
    final bool canWorkCallbacks = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.workVisitorCallbacks);
    // The console's `canOpenMember` (`members.view`).
    final bool canOpenMember = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.lookUpMember);
    // Also what keeps `VisitorActions` alive across an Arrived: an unwatched
    // auto-disposed notifier is gone before the RPC answers.
    final bool busy = ref.watch(visitorActionsProvider);
    final int newBookings = ref.watch(newAppBookingsCountProvider).value ?? 0;
    // "Needs a call" is where the log opens, so it is not a filter to flag.
    final bool defaultStatus = filter.status == VisitorStatusFilter.open;
    final bool filtered =
        !defaultStatus ||
        filter.source != null ||
        filter.sort != VisitorSort.standard;

    // The shell's branch selection is the log's branch filter. Pushed in a
    // post-frame callback because reading a provider is not a legal place to
    // write one, and the scope changes when someone uses the switcher.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final next = scope.effectiveBranchIds;
      if (!_sameScope(next, ref.read(visitorFilterProvider).branchIds)) {
        ref.read(visitorFilterProvider.notifier).setBranchIds(next);
      }
    });

    // An append that failed has to be said out loud: a list that silently
    // stops growing is indistinguishable from one that has ended.
    ref.listen<AsyncValue<VisitorListState>>(visitorListProvider, (
      AsyncValue<VisitorListState>? previous,
      AsyncValue<VisitorListState> next,
    ) {
      final failure = next.value?.appendFailure;
      if (failure != null && failure != previous?.value?.appendFailure) {
        showFailureSnackBar(
          context,
          failure,
          onRetry: failure.isRefusal
              ? null
              : () => ref.read(visitorListProvider.notifier).loadMore(),
        );
      }
    });

    return Scaffold(
      body: Column(
        children: <Widget>[
          _SearchField(
            controller: _search,
            onSubmitted: (String value) =>
                ref.read(visitorFilterProvider.notifier).setQuery(value),
            trailing: _FilterButton(active: filtered, newBookings: newBookings),
          ),
          if (filtered)
            ActiveFilterChip(
              key: const ValueKey<String>('visitor-active-filter'),
              label: <String>[
                if (!defaultStatus)
                  visitorStatusFilterLabel(
                    VisitorStatusFilterName.values.firstWhere(
                      (VisitorStatusFilterName name) =>
                          _filterFor(name) == filter.status,
                    ),
                  ),
                if (filter.source == kVisitorSourceApp) 'From app',
                if (filter.sort != VisitorSort.standard)
                  _sortLabel(filter.sort, filter.source),
              ].join(' · '),
              onRemoved: () {
                ref.read(visitorFilterProvider.notifier)
                  ..setStatus(VisitorStatusFilter.open)
                  ..setSource(null)
                  ..setSort(VisitorSort.standard);
              },
            ),
          _CountLine(
            listing: listing,
            lead: defaultStatus
                ? visitorStatusFilterLabel(VisitorStatusFilterName.open)
                : null,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(visitorListProvider.notifier).refresh(),
              child: AsyncValueView<VisitorListState>(
                value: listing,
                onRetry: () => ref.invalidate(visitorListProvider),
                isEmpty: (VisitorListState state) => state.rows.isEmpty,
                emptyMessage: filter.status == VisitorStatusFilter.open
                    ? 'No callbacks outstanding.'
                    : 'No walk-ins match. Log one when someone comes in.',
                emptyAction: FilledButton.tonal(
                  onPressed: () => _openForm(context),
                  child: const Text('Log a walk-in'),
                ),
                data: (VisitorListState state) => ListView.separated(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Room for the last row to scroll clear of the button.
                  padding: EdgeInsets.only(
                    bottom:
                        MediaQuery.paddingOf(context).bottom +
                        kListFabClearance,
                  ),
                  itemCount: state.rows.length + (state.loadingMore ? 1 : 0),
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    indent: Brand.spaceMd,
                    endIndent: Brand.spaceMd,
                  ),
                  itemBuilder: (BuildContext context, int index) {
                    if (index >= state.rows.length) {
                      return const Padding(
                        padding: EdgeInsets.all(Brand.spaceMd),
                        child: Center(
                          child: SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }
                    final Visitor visitor = state.rows[index];
                    return VisitorTile(
                      visitor: visitor,
                      onCall: (String phone) => dialPhone(context, phone),
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              VisitorDetailScreen(visitorId: visitor.id),
                        ),
                      ),
                      hint: state.hints[visitor.id],
                      onOpenMember: !canOpenMember
                          ? null
                          : (String memberId) =>
                                Navigator.of(context).push<void>(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        MemberDetailScreen(memberId: memberId),
                                  ),
                                ),
                      onArrived: !canWorkCallbacks
                          ? null
                          : () => _markArrived(visitor),
                      arrivedBusy: busy,
                      onRowAction: !canWorkCallbacks
                          ? null
                          : (VisitorRowAction action) =>
                                _onRowAction(context, visitor, action),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'visitor-log-fab',
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Log walk-in'),
        onPressed: () => _openForm(context),
      ),
    );
  }

  /// Someone who booked in the app has walked in. One tap, no confirmation.
  Future<void> _markArrived(Visitor visitor) async {
    if (ref.read(visitorActionsProvider)) {
      return;
    }
    final VisitorActionResult result = await ref
        .read(visitorActionsProvider.notifier)
        .markArrived(visitor.id);
    if (!mounted) {
      return;
    }
    switch (result) {
      case VisitorActionSucceeded():
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Marked arrived.')));
      case VisitorActionFailed(:final failure):
        // The database's own sentence, verbatim: "That visitor has already
        // been marked arrived" is a fact about a double tap from two desks.
        showFailureSnackBar(context, failure);
    }
  }

  /// The row menu, mirroring the console's: the gym's own welcome in one tap,
  /// or the sheet when this one person needs something else said.
  Future<void> _onRowAction(
    BuildContext context,
    Visitor visitor,
    VisitorRowAction action,
  ) async {
    switch (action) {
      case VisitorRowAction.sendWelcome:
        await _sendWelcome(visitor);
      case VisitorRowAction.sendMessage:
        await showVisitorMessageSheet(
          context,
          visitorId: visitor.id,
          fullName: visitor.fullName,
        );
    }
  }

  /// No sheet and no preview: a null body means the wording is rendered in
  /// Postgres from the gym's own template, which is what keeps a welcome sent
  /// by hand identical to the one the insert trigger would have sent.
  // Takes no `BuildContext`: the one it needs is this State's own, which is
  // what `mounted` actually guards. A context passed in as an argument is a
  // different object and the guard says nothing about it -- which is what
  // `use_build_context_synchronously` was pointing at.
  Future<void> _sendWelcome(Visitor visitor) async {
    final SendMessageResult result = await ref
        .read(sendMessageProvider.notifier)
        .toVisitor(
          visitorId: visitor.id,
          event: NotificationEvent.visitorWelcome,
        );
    if (!mounted) {
      return;
    }
    switch (result) {
      case SendMessageSucceeded():
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text(kQueuedMessage)));
      case SendMessageFailed(:final failure):
        // Verbatim. An unreachable number, no gateway on the channel, a
        // converted visitor and the two-minute guard are all whole sentences
        // the database raises, and none of them is a crash.
        showFailureSnackBar(context, failure);
    }
  }

  Future<void> _openForm(BuildContext context) async {
    await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const VisitorFormScreen()),
    );
  }

  static bool _sameScope(List<String>? a, List<String>? b) {
    if (a == null || b == null) {
      return a == null && b == null;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onSubmitted,
    required this.trailing,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  /// Sits beside the box, at the right edge -- the filter menu.
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        // Puts the button's glyph on the 16 px gutter.
        Brand.spaceXs,
        Brand.spaceXs,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                // Name or phone, because someone who enquired last month and
                // walks back in is looked up by whichever the desk has to
                // hand.
                hintText: 'Search name or phone',
                isDense: true,
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          controller.clear();
                          onSubmitted('');
                        },
                      ),
              ),
              onSubmitted: onSubmitted,
            ),
          ),
          const SizedBox(width: Brand.spaceXs),
          trailing,
        ],
      ),
    );
  }
}

/// Where they stand, where they came from, and the order.
///
/// "From app" is a check of its own rather than one of the statuses: it is a
/// different question and combines with any of them. It carries the count of
/// bookings nobody has acted on yet.
class _FilterButton extends ConsumerWidget {
  const _FilterButton({required this.active, required this.newBookings});

  final bool active;
  final int newBookings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FilterMenuButton(
      key: const ValueKey<String>('visitor-filter-menu'),
      active: active,
      itemBuilder: (BuildContext context) {
        final VisitorListFilter filter = ref.read(visitorFilterProvider);
        final bool fromApp = filter.source == kVisitorSourceApp;
        return <PopupMenuEntry<VoidCallback>>[
          filterMenuHeading(context, 'Show'),
          for (final VisitorStatusFilterName name
              in VisitorStatusFilterName.values)
            filterMenuChoice(
              key: ValueKey<String>('visitor-filter-${name.name}'),
              label: visitorStatusFilterLabel(name),
              checked: _filterFor(name) == filter.status,
              onChosen: () => ref
                  .read(visitorFilterProvider.notifier)
                  .setStatus(_filterFor(name)),
            ),
          const PopupMenuDivider(),
          filterMenuChoice(
            key: const ValueKey<String>('visitor-source-app'),
            label: 'From app',
            checked: fromApp,
            trailing: newBookings == 0
                ? null
                : Semantics(
                    label: '$newBookings new',
                    excludeSemantics: true,
                    child: Badge(
                      key: const ValueKey<String>('visitor-source-app-count'),
                      label: Text('$newBookings'),
                    ),
                  ),
            onChosen: () => ref
                .read(visitorFilterProvider.notifier)
                .setSource(fromApp ? null : kVisitorSourceApp),
          ),
          const PopupMenuDivider(),
          filterMenuHeading(context, 'Sort by'),
          for (final VisitorSort sort in VisitorSort.values)
            filterMenuChoice(
              key: ValueKey<String>('visitor-sort-${sort.name}'),
              label: _sortLabel(sort, filter.source),
              checked: sort == filter.sort,
              onChosen: () =>
                  ref.read(visitorFilterProvider.notifier).setSort(sort),
            ),
        ];
      },
    );
  }
}

class _CountLine extends StatelessWidget {
  const _CountLine({required this.listing, this.lead});

  final AsyncValue<VisitorListState> listing;

  /// The name of the default view, which no chip announces.
  final String? lead;

  @override
  Widget build(BuildContext context) {
    final state = listing.value;
    if (state == null || state.rows.isEmpty) {
      return const SizedBox(height: Brand.spaceSm + Brand.spaceXs);
    }

    // Both numbers, because "12" alone does not say whether the desk is
    // looking at the whole filter or the first page of it.
    final count = state.rows.length >= state.total
        ? '${state.total} walk-in${state.total == 1 ? '' : 's'}'
        : 'Showing ${state.rows.length} of ${state.total}';
    final text = <String>[?lead, count].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        Brand.spaceSm,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
