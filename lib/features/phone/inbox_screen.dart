// Phone: the gym SIM as a phone -- SMS conversations, the call log, and the
// numbers that get no offers.
//
// Mirrors `app/(app)/phone/page.tsx`: three tabs (Messages, Calls, and here
// Opt-outs, the one part of the console's Settings tab that belongs on a phone),
// each carrying its own unread count. Call forwarding, delivery reports and the
// SIM settings are not here: they queue commands to the modem and stay on the
// console.
//
// OWNER AND MANAGER. The destination is offered on `usePhone`, which is UX; the
// RPCs refuse anyone else with 42501 and `FailureView` shows the database's own
// sentence (`phoneFailure` keeps it).
//
// WHEN IT READS
//
// The staff shell builds every destination at once and keeps them mounted, so
// this screen builds nothing until Phone has been the destination on screen
// once: `phone_conversations` unions every SMS the gym has sent, and an owner
// who never opens Phone should not pay for it at every launch. From then on:
//
//   - it reads when it is opened and on pull-to-refresh;
//   - while it is on screen and the app is in the foreground it re-reads every
//     45 s (`PhonePoller`), and at once when Phone becomes the destination again
//     or the app returns -- never from a hidden tab;
//   - the unread count behind the menu badge is also watched by the shell's menu
//     button, and kept current off screen by the shared badge refresh
//     (`staff_badge_refresh.dart`), not by this screen.
//
// The list is searched as it is typed. With every conversation already loaded
// (fewer than `kPhoneConversationLimit`) the phone filters them itself; past
// that the database is asked once the typing stops.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/features/common/docked_action.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/list_kit.dart';
import 'package:logfitness_flutter/features/common/search_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/phone/calls_tab.dart';
import 'package:logfitness_flutter/features/phone/new_message_sheet.dart';
import 'package:logfitness_flutter/features/phone/opt_outs_tab.dart';
import 'package:logfitness_flutter/features/phone/phone_inbox_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_polling.dart';
import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';
import 'package:logfitness_flutter/features/phone/thread_screen.dart';
import 'package:logfitness_flutter/features/phone/widgets/conversation_tile.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

enum PhoneTab { messages, calls, optOuts }

Key phoneTabKey(PhoneTab tab) => ValueKey<String>('phone-tab-${tab.name}');
const Key phoneSearchKey = ValueKey<String>('phone-search');
const Key phoneNewMessageKey = ValueKey<String>('phone-new-message');

class PhoneInboxScreen extends ConsumerStatefulWidget {
  const PhoneInboxScreen({super.key});

  @override
  ConsumerState<PhoneInboxScreen> createState() => _PhoneInboxScreenState();
}

class _PhoneInboxScreenState extends ConsumerState<PhoneInboxScreen> {
  PhoneTab _tab = PhoneTab.messages;
  final TextEditingController _search = TextEditingController();
  final SearchDebounce _debounce = SearchDebounce();
  final SearchView<List<PhoneConversation>> _searchView =
      SearchView<List<PhoneConversation>>();

  /// Whether Phone has ever been the destination on screen. See the header.
  bool _visited = false;

  @override
  void dispose() {
    _debounce.cancel();
    _search.dispose();
    super.dispose();
  }

  /// One poll: the counts, and whatever the selected tab shows.
  Future<void> _poll() async {
    ref.invalidate(phoneUnreadProvider);
    switch (_tab) {
      case PhoneTab.messages:
        await ref.read(phoneConversationsProvider.notifier).refresh();
      case PhoneTab.calls:
        await ref.read(phoneCallsProvider.notifier).refresh();
      case PhoneTab.optOuts:
        await ref.read(phoneOptOutsProvider.notifier).refresh();
    }
  }

  Future<void> _newMessage() async {
    final String? to = await showNewMessageSheet(context);
    if (to != null && mounted) await openPhoneThread(context, to);
  }

  @override
  Widget build(BuildContext context) {
    final bool active = isStaffDestinationActive(ref, kPhoneDestinationId);
    if (!_visited) {
      if (!active) return const SizedBox.shrink();
      _visited = true;
      // The box starts from what is applied, so the two cannot begin apart.
      _search.text = ref.read(phoneSearchProvider);
    }

    // Held for the screen's whole life, not the Messages tab's: the tab is
    // unmounted whenever Calls or Opt-outs is selected, and the search box (in
    // `_search`, here) is not. Without this the provider is disposed with the
    // tab, resets to empty, and the box keeps showing a search the list no
    // longer applies.
    ref.watch(phoneSearchProvider);

    // The tab counts are drawn only while Phone is on screen; off screen this
    // widget must not rebuild every time the badge's count changes.
    final PhoneUnreadCounts counts = active
        ? ref.watch(phoneUnreadProvider).value ?? PhoneUnreadCounts.none
        : PhoneUnreadCounts.none;

    return Scaffold(
      body: PhonePoller(
        onPoll: _poll,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Brand.spaceMd,
                Brand.spaceSm,
                Brand.spaceMd,
                Brand.spaceSm,
              ),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<PhoneTab>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<PhoneTab>>[
                    ButtonSegment<PhoneTab>(
                      value: PhoneTab.messages,
                      label: _TabLabel(
                        key: phoneTabKey(PhoneTab.messages),
                        text: 'Messages',
                        count: counts.sms,
                      ),
                    ),
                    ButtonSegment<PhoneTab>(
                      value: PhoneTab.calls,
                      label: _TabLabel(
                        key: phoneTabKey(PhoneTab.calls),
                        text: 'Calls',
                        count: counts.calls,
                      ),
                    ),
                    ButtonSegment<PhoneTab>(
                      value: PhoneTab.optOuts,
                      label: _TabLabel(
                        key: phoneTabKey(PhoneTab.optOuts),
                        text: 'Opt-outs',
                        count: 0,
                      ),
                    ),
                  ],
                  selected: <PhoneTab>{_tab},
                  onSelectionChanged: (Set<PhoneTab> next) =>
                      setState(() => _tab = next.first),
                ),
              ),
            ),
            Expanded(
              // Only the selected tab is built, so only its list is read and
              // watched; the others are gone until chosen.
              child: switch (_tab) {
                PhoneTab.messages => _MessagesTab(
                  search: _search,
                  debounce: _debounce,
                  searchView: _searchView,
                ),
                PhoneTab.calls => const CallsTab(),
                PhoneTab.optOuts => const OptOutsTab(),
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar:
          _tab == PhoneTab.messages &&
              ref
                  .watch(staffCapabilitiesProvider)
                  .contains(StaffCapability.replyFromPhone)
          ? DockedAction(
              key: phoneNewMessageKey,
              label: 'New message',
              icon: Icons.edit_outlined,
              onPressed: _newMessage,
            )
          : null,
    );
  }
}

/// A tab's name, and how many are waiting in it. "99+" past ninety-nine.
class _TabLabel extends StatelessWidget {
  const _TabLabel({required this.text, required this.count, super.key});

  final String text;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      label: count > 0 ? '$text, $count unread' : text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
          if (count > 0) ...<Widget>[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(Brand.radiusLarge),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MessagesTab extends ConsumerStatefulWidget {
  const _MessagesTab({
    required this.search,
    required this.debounce,
    required this.searchView,
  });

  final TextEditingController search;

  /// The screen's, as the box is: both outlive this tab.
  final SearchDebounce debounce;
  final SearchView<List<PhoneConversation>> searchView;

  @override
  ConsumerState<_MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends ConsumerState<_MessagesTab> {
  Future<void> _refresh() async {
    final failure = await ref
        .read(phoneConversationsProvider.notifier)
        .refresh();
    if (failure != null && mounted) {
      showFailureSnackBar(context, failure);
    }
  }

  void _send(String value) {
    if (mounted) ref.read(phoneSearchProvider.notifier).set(value);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<PhoneConversation>> conversations = ref.watch(
      phoneConversationsProvider,
    );
    final String applied = ref.watch(phoneSearchProvider);
    final TextEditingController search = widget.search;
    final String typed = search.text.trim();

    final List<PhoneConversation>? loaded = conversations.value;
    final bool allLoaded =
        applied.isEmpty &&
        loaded != null &&
        loaded.length < kPhoneConversationLimit;

    final AsyncValue<List<PhoneConversation>> shown;
    if (allLoaded) {
      widget.debounce.cancel();
      shown = typed.isEmpty
          ? conversations
          : conversations.whenData(
              (List<PhoneConversation> rows) =>
                  filterConversations(rows, typed),
            );
    } else {
      // Also picks up a term whose send was never scheduled.
      if (typed.isNotEmpty && typed != applied && !widget.debounce.isPending) {
        widget.debounce.run(typed, _send);
      }
      shown = widget.searchView.resolve(
        value: conversations,
        typed: typed,
        applied: applied,
      );
    }

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            0,
            Brand.spaceMd,
            Brand.spaceSm,
          ),
          child: TextField(
            key: phoneSearchKey,
            controller: search,
            textInputAction: TextInputAction.search,
            onChanged: (String value) {
              widget.debounce.cancel();
              if (value.trim().isEmpty && applied.isNotEmpty) _send('');
              setState(() {});
            },
            onSubmitted: (String value) {
              if (allLoaded) return;
              widget.debounce.cancel();
              _send(value);
            },
            decoration: InputDecoration(
              hintText: 'Name or number',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: typed.isEmpty && applied.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Clear search',
                      onPressed: () {
                        widget.debounce.cancel();
                        search.clear();
                        _send('');
                        setState(() {});
                      },
                    ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: AsyncListView<List<PhoneConversation>>(
              value: shown,
              onRetry: () => ref.invalidate(phoneConversationsProvider),
              isEmpty: (List<PhoneConversation> rows) => rows.isEmpty,
              skeleton: const SkeletonRows(count: 7, leading: 40),
              emptyIcon: Icons.sms_outlined,
              emptyMessage: typed.isEmpty
                  ? 'No messages yet. SMS sent to the gym SIM show here. '
                        'Start one with New message.'
                  : 'No conversations match. Try a name or part of the number.',
              data: (List<PhoneConversation> rows) => ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (BuildContext context, int index) {
                  final PhoneConversation row = rows[index];
                  return ConversationTile(
                    conversation: row,
                    now: DateTime.now(),
                    onTap: () => openPhoneThread(context, row.msisdn),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
