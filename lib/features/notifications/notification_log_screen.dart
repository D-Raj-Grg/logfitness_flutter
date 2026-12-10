// The delivery log.
//
// The question this screen answers is the one an owner asks the morning after
// a sweep: did last night's reminders actually go out, and if not, why not. So
// the four counts lead, the live-refresh line sits under them saying whether
// what is on screen is still moving, and the rows are the console's
// `/notifications` table rewritten for a thumb.
//
// A widget that builds a PostgREST query is a review failure (PLANNING.md §6):
// everything here goes through the controllers in this folder.
//
// THE ROUTE BANNER IS OWNER-ONLY, and the gate is inside it.
// `notification_providers` has an owner-only SELECT policy, so a manager's read
// of it comes back **empty rather than refused** -- and a manager is exactly who
// this screen is for besides the owner. A banner derived from that read would
// tell a manager that a gym with three working gateways has none, so
// `SmsRouteBanner` draws nothing without `configureNotifications`.
//
// THE ROW MENU NEVER OFFERS "SEND AGAIN" ON A PIN TEXT. Forgot PIN and the app
// invites scrub their PIN once final, so `retry_notification` refuses them with
// "A PIN text cannot be sent again." The menu says that sentence instead, and
// offers "Send new PIN" / "Send new invite" when the host passes
// [NotificationLogScreen.onSendNewPin]. `MessagesScreen` does, opening the
// member's PIN sheet or the invite sheet.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/notifications/notification_message.dart';
import 'package:logfitness_flutter/data/notifications/notification_queries.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/list_kit.dart';
import 'package:logfitness_flutter/features/common/search_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/notifications/notification_actions_controller.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/notifications/notification_live_refresh.dart';
import 'package:logfitness_flutter/features/notifications/notification_log_controller.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/notifications/widgets/notification_filter_sheet.dart';
import 'package:logfitness_flutter/features/notifications/widgets/notification_tile.dart';
import 'package:logfitness_flutter/features/notifications/widgets/sms_route_banner.dart';
import 'package:logfitness_flutter/features/staff/destination_visibility.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// Makes a new PIN and sends it, for a PIN text that did not go out: "Send new
/// PIN" / "Send new invite".
///
/// A result is shown on a snackbar like the other two row actions'. Null means
/// the host has already said what there was to say (it opened a sheet that
/// reports for itself). The host is responsible for refreshing the log
/// (`NotificationActions` does that for its own writes).
typedef SendNewPinCallback =
    Future<NotificationActionResult?> Function(NotificationMessage message);

class NotificationLogScreen extends ConsumerStatefulWidget {
  const NotificationLogScreen({this.onSendNewPin, super.key});

  /// See [SendNewPinCallback]. Absent means the row menu has no new-PIN entry.
  final SendNewPinCallback? onSendNewPin;

  @override
  ConsumerState<NotificationLogScreen> createState() =>
      _NotificationLogScreenState();
}

class _NotificationLogScreenState extends ConsumerState<NotificationLogScreen>
    with DestinationVisibility<NotificationLogScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();
  final SearchDebounce _debounce = SearchDebounce();
  final SearchView<NotificationLogState> _searchView =
      SearchView<NotificationLogState>();

  void _applySearch(String value) {
    if (mounted) {
      ref.read(notificationFilterProvider.notifier).setQuery(value);
    }
  }

  @override
  String get destinationId => 'notifications';

  /// Polls only while the Messages destination is on screen, and re-reads once
  /// on the way back to it. This lives with the tab it drives, not on
  /// `MessagesScreen`: reading a poller builds it, and building it fetches a
  /// list the reader may have no tab for.
  @override
  void onVisibilityChanged(bool visible, {required bool first}) {
    final NotificationLiveRefresh poller = ref.read(
      notificationLiveRefreshProvider.notifier,
    );
    visible ? poller.onResumed() : poller.onBackgrounded();
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    _debounce.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final double remaining =
        _scroll.position.maxScrollExtent - _scroll.position.pixels;
    // Fetch before the list actually ends, so a scroll does not stop dead
    // waiting for a round trip. `loadMore` is itself a no-op when there is
    // nothing more or a fetch is already running, so firing early is cheap.
    // Not on its own after "too many requests": a scroll would ask again with
    // every pixel.
    final AppFailure? failure = ref
        .read(notificationLogProvider)
        .value
        ?.appendFailure;
    if (remaining < 400 && failure?.kind != FailureKind.rateLimited) {
      ref.read(notificationLogProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final NotificationListFilter filter = ref.watch(notificationFilterProvider);
    final AsyncValue<NotificationLogState> listing = _searchView.resolve(
      value: ref.watch(notificationLogProvider),
      typed: _search.text,
      applied: filter.query ?? '',
      scope: (
        filter.branchIds?.join(','),
        filter.status,
        filter.event,
        filter.channel,
      ),
    );
    // Read so the poller is alive for as long as this screen is. Nothing else
    // instantiates it, and a notifier nobody watches never builds its timer.
    final NotificationLiveRefreshState live = ref.watch(
      notificationLiveRefreshProvider,
    );
    final bool canAct = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.viewNotificationLog);
    // Names for the "Via SIM" rows. Empty until the read lands, or if it fails,
    // and a row is then still true -- it just does not say which reader.
    final Map<String, String> readerNames = ref.watch(smsModemNamesProvider);

    // The shell's branch selection is the log's branch filter, and
    // `NotificationFilter.build` watches the scope itself rather than having it
    // pushed in here after the first frame -- see the comment there. So this
    // screen does not read the scope at all.

    // "Clear filters" in the sheet drops the search term too, so the field has
    // to stop showing one. Without this the box reads as a live filter that is
    // no longer being applied.
    ref.listen<NotificationListFilter>(notificationFilterProvider, (
      NotificationListFilter? previous,
      NotificationListFilter next,
    ) {
      if (previous?.query != null &&
          next.query == null &&
          _search.text.isNotEmpty) {
        _debounce.cancel();
        _search.clear();
      }
    });

    // An append that failed has to be said out loud: a list that silently
    // stops growing is indistinguishable from one that has ended.
    ref.listen<AsyncValue<NotificationLogState>>(notificationLogProvider, (
      AsyncValue<NotificationLogState>? previous,
      AsyncValue<NotificationLogState> next,
    ) {
      final AppFailure? failure = next.value?.appendFailure;
      if (failure != null && failure != previous?.value?.appendFailure) {
        showFailureSnackBar(
          context,
          failure,
          onRetry: failure.isRefusal
              ? null
              : () => ref.read(notificationLogProvider.notifier).loadMore(),
        );
      }
    });

    return Scaffold(
      body: Column(
        children: <Widget>[
          const SmsRouteBanner(
            idle:
                'Reminders are worked out every night but nothing goes out '
                'until it can.',
          ),
          _SearchRow(
            controller: _search,
            filterCount: _extraFilterCount(filter),
            onChanged: (String value) {
              setState(() {});
              _debounce.run(value, _applySearch);
            },
            onSubmitted: (String value) {
              setState(() {});
              _debounce.cancel();
              _applySearch(value);
            },
            onOpenFilters: () => showNotificationFilterSheet(context),
          ),
          const _StatusFilterRow(),
          _ResultsLine(listing: listing, live: live),
          const Divider(height: 1),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () {
                // The route can change under a reader who has left the screen
                // open (the SIM drops, the owner switches route), and the list
                // is what a pull is for -- so the banner is asked again too,
                // but not awaited: it must not hold the spinner.
                ref
                  ..invalidate(notificationStatusCountsProvider)
                  ..invalidate(smsSendingStatusProvider)
                  ..invalidate(smsModemDevicesProvider);
                return ref.read(notificationLogProvider.notifier).refresh();
              },
              child: AsyncListView<NotificationLogState>(
                value: listing,
                skeleton: const SkeletonRows(leading: 40),
                onRetry: () => ref.invalidate(notificationLogProvider),
                isEmpty: (NotificationLogState state) => state.rows.isEmpty,
                // Two different sentences, because they are two different
                // facts. "Nothing has been sent yet" about a gym that sends
                // three hundred messages a week, seen because a chip was left
                // on, is a lie the reader will believe.
                emptyMessage: filter.isFiltered
                    ? 'Nothing matches this filter.'
                    : 'Nothing has been sent yet. Reminders start going out once a '
                          'gateway is set up in Settings. Until then nothing is queued '
                          'and nothing is charged.',
                emptyAction: filter.isFiltered
                    ? TextButton(
                        onPressed: () => ref
                            .read(notificationFilterProvider.notifier)
                            .clear(),
                        child: const Text('Clear filters'),
                      )
                    : null,
                data: (NotificationLogState state) => ListView.separated(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: state.rows.length + (_hasFooter(state) ? 1 : 0),
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (BuildContext context, int index) {
                    if (index >= state.rows.length) {
                      return _ListFooter(
                        state: state,
                        onRetry: () => ref
                            .read(notificationLogProvider.notifier)
                            .loadMore(),
                      );
                    }
                    final NotificationMessage message = state.rows[index];
                    return NotificationTile(
                      key: ValueKey<String>(message.id),
                      message: message,
                      // TODO(notifications): the log carries `created_by`, a
                      // staff id, and there is no staff-name repository in
                      // `lib/data/` to resolve it against -- `current_staff()`
                      // answers for the signed-in person only. Until one
                      // exists the row says "by" nobody rather than "by
                      // 3f2a-...". Reported to the orchestrator as a gap.
                      senderName: null,
                      deviceName: message.deviceId == null
                          ? null
                          : readerNames[message.deviceId],
                      trailing: canAct
                          ? _RowActions(
                              message: message,
                              onSendNewPin: widget.onSendNewPin,
                            )
                          : null,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The list gets a trailing cell while a page is loading, and after one
  /// failed -- in the second case it is the retry, not a spinner.
  static bool _hasFooter(NotificationLogState state) =>
      state.loadingMore || state.appendFailure != null;

  /// How many of the sheet's filters are on, for the badge on its button.
  /// Status is excluded: it has its own visible chip row.
  static int _extraFilterCount(NotificationListFilter filter) =>
      (filter.event != null ? 1 : 0) + (filter.channel != null ? 1 : 0);
}

/// One row of status filters, with the counts folded in.
///
/// This used to be two rows -- a strip of counts and, under it, a second strip
/// of the same statuses as chips -- so every status appeared twice and the
/// screen spent its first third on controls. The counts are of the whole branch
/// scope, not of the current filter: they are the denominator the filter is
/// read against, and a "Failed 0" that only means "0 among the twelve rows
/// matching your search" is worse than no number at all.
///
/// `sending` and `cancelled` have no count (the summary only counts four), but
/// are still rows somebody may want to isolate, so they follow without one.
class _StatusFilterRow extends ConsumerWidget {
  const _StatusFilterRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NotificationStatus? selected = ref.watch(
      notificationFilterProvider.select(
        (NotificationListFilter filter) => filter.status,
      ),
    );
    // A failed count is not worth a FailureView over a log that loaded: the
    // list underneath is the screen. The chips just lose their numbers.
    final NotificationStatusCounts? counts = ref
        .watch(notificationStatusCountsProvider)
        .value;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    void select(NotificationStatus? status) =>
        ref.read(notificationFilterProvider.notifier).setStatus(status);

    // Failed is the only chip that asks for attention, and only while there is
    // something to attend to.
    final bool anyFailed =
        counts != null && counts[NotificationStatus.failed] > 0;

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Brand.spaceMd),
        children: <Widget>[
          _chip(
            key: 'notification-filter-all',
            label: 'All',
            selected: selected == null,
            onSelected: (_) => select(null),
          ),
          for (final NotificationStatus status in <NotificationStatus>[
            ...kSummaryStatuses,
            NotificationStatus.sending,
            NotificationStatus.cancelled,
          ])
            _chip(
              key: 'notification-filter-${status.name}',
              label: counts != null && kSummaryStatuses.contains(status)
                  ? '${notificationStatusShort(status)} ${counts[status]}'
                  : notificationStatusShort(status),
              selected: selected == status,
              onSelected: (bool now) => select(now ? status : null),
              alert: status == NotificationStatus.failed && anyFailed,
              scheme: scheme,
            ),
        ],
      ),
    );
  }

  static Widget _chip({
    required String key,
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
    bool alert = false,
    ColorScheme? scheme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: Brand.spaceSm),
      child: Center(
        child: FilterChip(
          key: ValueKey<String>(key),
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          visualDensity: VisualDensity.compact,
          side: alert && !selected && scheme != null
              ? BorderSide(color: scheme.error)
              : null,
          labelStyle: alert && !selected && scheme != null
              ? TextStyle(color: scheme.error)
              : null,
          onSelected: onSelected,
        ),
      ),
    );
  }
}

/// "134 messages", or "20 of 134", and beside it whether the list is still
/// moving. One line where there were two, and nothing at all while there is
/// nothing to say. Both live strings are the console's, verbatim.
class _ResultsLine extends ConsumerWidget {
  const _ResultsLine({required this.listing, required this.live});

  final AsyncValue<NotificationLogState> listing;
  final NotificationLiveRefreshState live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? quiet = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final NotificationLogState? state = listing.value;
    // Both numbers, because "20" alone does not say whether the reader is
    // looking at the whole filter or the first page of it.
    final String? count = state == null || state.rows.isEmpty
        ? null
        : state.rows.length >= state.total
        ? '${state.total} message${state.total == 1 ? '' : 's'}'
        : '${state.rows.length} of ${state.total}';

    if (count == null && live.pending == 0) {
      return const SizedBox(height: Brand.spaceXs);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        0,
        Brand.spaceMd,
        Brand.spaceXs,
      ),
      child: Row(
        children: <Widget>[
          if (count != null) Text(count, style: quiet),
          // Flexible, with the status pushed to the far edge: on a narrow
          // phone or at a larger text size the two no longer share a line, and
          // an unwrapped Row would clip the live status rather than wrap it.
          if (live.pending > 0)
            Flexible(
              child: Align(
                alignment: Alignment.centerRight,
                child: live.gaveUp
                    ? TextButton(
                        key: const ValueKey<String>('notification-live-resume'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => ref
                            .read(notificationLiveRefreshProvider.notifier)
                            .resume(),
                        child: const Text(
                          'Stopped checking. Check again',
                          textAlign: TextAlign.end,
                        ),
                      )
                    : Text(
                        '${live.pending} still moving — this list updates '
                        'itself',
                        style: quiet,
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({
    required this.controller,
    required this.filterCount,
    required this.onChanged,
    required this.onSubmitted,
    required this.onOpenFilters,
  });

  final TextEditingController controller;
  final int filterCount;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onOpenFilters;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceSm,
        Brand.spaceSm,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              key: const ValueKey<String>('notification-search'),
              controller: controller,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                // Number or wording: the log is searched either by who was
                // meant to get it or by what it said, and `to_address` and
                // `body` are the two columns the query covers.
                hintText: 'Number, address or wording',
                isDense: true,
                // Rebuilt off the controller itself. Reading `controller.text`
                // straight into a StatelessWidget's build only re-evaluates
                // when something *else* rebuilds the parent, so the clear
                // button appeared and disappeared on the poll tick rather than
                // on the keystroke that changed the field.
                suffix: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (BuildContext context, TextEditingValue value, _) =>
                      value.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          key: const ValueKey<String>(
                            'notification-search-clear',
                          ),
                          tooltip: 'Clear the search',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            controller.clear();
                            onSubmitted('');
                          },
                        ),
                ),
              ),
              onChanged: onChanged,
              onSubmitted: onSubmitted,
            ),
          ),
          IconButton(
            key: const ValueKey<String>('notification-filter-button'),
            tooltip: 'Reason and channel',
            onPressed: onOpenFilters,
            icon: Badge(
              // Badge only when something is on, so the button does not look
              // like it is always doing something.
              isLabelVisible: filterCount > 0,
              label: Text('$filterCount'),
              child: const Icon(Icons.tune),
            ),
          ),
        ],
      ),
    );
  }
}

/// The cell under the last row: a spinner while the next page is coming, or
/// the way to ask for it again after one did not.
class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.state, required this.onRetry});

  final NotificationLogState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.appendFailure != null) {
      return Padding(
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: Center(
          child: TextButton.icon(
            key: const ValueKey<String>('notification-append-retry'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            // The snackbar carried the reason; this is only the way back.
            label: const Text('Load more'),
          ),
        ),
      );
    }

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
}

/// The row's overflow menu.
///
/// Offered only to a `viewNotificationLog` holder, and only the entries the
/// row's own status actually allows -- `retry_notification` takes a failed,
/// cancelled or not-sent message and `cancel_notification` takes one that has
/// not been claimed yet. Hiding the rest is UX; the RPC is what refuses.
///
/// A PIN text is the exception to the first of those: it is refused in every
/// state, so where "Send again" would be the menu says why instead
/// ([kPinTextCannotBeResent]) and, once a host supplies [onSendNewPin], offers
/// the new-PIN button the console shows in its place.
class _RowActions extends ConsumerWidget {
  const _RowActions({required this.message, required this.onSendNewPin});

  final NotificationMessage message;
  final SendNewPinCallback? onSendNewPin;

  static const String _retry = 'retry';
  static const String _cancel = 'cancel';
  static const String _newPin = 'new-pin';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Not `SizedBox.shrink()`: the menu's width is reserved so the times on
    // rows with and without actions line up down the right edge.
    if (!message.isResendable &&
        !message.isCancellable &&
        !message.canSendNewPin) {
      return const SizedBox(width: 40);
    }

    final PinMessageKind? pinKind = message.pinKind;
    // "Send new PIN" is the console's `members.pin` (`managePins`); "Send new
    // invite" is `members.app_invite` (`inviteToApp`). Seeing the log is
    // neither. UX only: the RPCs refuse independently.
    final Set<StaffCapability> capabilities = ref.watch(
      staffCapabilitiesProvider,
    );
    final bool canSendNewPin = switch (pinKind) {
      PinMessageKind.reset => capabilities.contains(StaffCapability.managePins),
      PinMessageKind.invite => capabilities.contains(
        StaffCapability.inviteToApp,
      ),
      null => false,
    };

    return PopupMenuButton<String>(
      key: ValueKey<String>('notification-actions-${message.id}'),
      icon: const Icon(Icons.more_vert),
      onSelected: (String action) => _run(context, ref, action),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        if (message.isResendable)
          const PopupMenuItem<String>(value: _retry, child: Text('Send again')),
        if (message.canSendNewPin) ...<PopupMenuEntry<String>>[
          // Always said, wired or not: it is the answer to "why is there no
          // Send again here". Disabled so it reads as a note, not a choice --
          // with its own colour, because the disabled style would grey it past
          // reading.
          PopupMenuItem<String>(
            key: ValueKey<String>('notification-pin-note-${message.id}'),
            enabled: false,
            child: Text(
              kPinTextCannotBeResent,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (onSendNewPin != null && pinKind != null && canSendNewPin)
            PopupMenuItem<String>(
              value: _newPin,
              child: Text(sendNewPinLabel(pinKind)),
            ),
        ],
        if (message.isCancellable)
          const PopupMenuItem<String>(value: _cancel, child: Text('Cancel')),
      ],
    );
  }

  Future<void> _run(BuildContext context, WidgetRef ref, String action) async {
    final NotificationActions actions = ref.read(
      notificationActionsProvider.notifier,
    );
    final SendNewPinCallback? sendNewPin = onSendNewPin;
    final NotificationActionResult? result;
    if (action == _retry) {
      result = await actions.retry(message.id);
    } else if (action == _newPin && sendNewPin != null) {
      result = await sendNewPin(message);
    } else if (action == _cancel) {
      result = await actions.cancel(message.id);
    } else {
      return;
    }

    if (result == null || !context.mounted) return;

    switch (result) {
      case NotificationActionSucceeded(message: final String said):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(said)));
      case NotificationActionFailed(:final AppFailure failure):
        // Never a retry on a refusal: repeating it produces the same refusal
        // and implies the reader did something wrong rather than that the role
        // is the problem (`failure_snackbar.dart`).
        showFailureSnackBar(context, failure);
    }
  }
}
