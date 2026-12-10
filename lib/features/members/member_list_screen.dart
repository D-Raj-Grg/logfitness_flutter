// The member list -- the console's `/members` on a phone.
//
// The desk asks one question of this screen: find me this person. So the
// search box is the first thing on it, and it takes the three things a front
// desk is ever told -- a phone number, a member code, or a name -- because the
// repository's `or()` expands the term into all three.
//
// Archived members are absent from every chip except Archived. That is not a
// convenience: a desk that sees the people it deliberately archived is the
// defect the filter exists to prevent, and the exclusion is enforced in
// `MembersRepository.listMembers`, not here.
//
// A widget that builds a PostgREST query is a review failure (PLANNING.md §6):
// everything here goes through `member_list_controller.dart`.
//
// **Who is on the member app** (Task 4.4): each row carries "On app" (signed in)
// or "Invited" (invite sent, not signed in), a line under the chips counts the
// active members by app state, and an owner or manager can invite many at once
// from the overflow beside the search box. The shell owns the app bar, so there
// is no app bar here to hang that on.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/app_invite.dart';
import 'package:logfitness_flutter/data/members/member_list_query.dart';
import 'package:logfitness_flutter/data/members/member_overview.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/domain/format/money.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/last_visit.dart';
import 'package:logfitness_flutter/data/photos/member_photos_repository.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/docked_action.dart';
import 'package:logfitness_flutter/features/members/widgets/member_avatar.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/members/app_invite_controller.dart';
import 'package:logfitness_flutter/features/members/app_invite_sheet.dart';
import 'package:logfitness_flutter/features/members/member_detail_screen.dart';
import 'package:logfitness_flutter/features/members/member_labels.dart';
import 'package:logfitness_flutter/features/members/member_list_controller.dart';
import 'package:logfitness_flutter/features/members/register_member_screen.dart';
import 'package:logfitness_flutter/features/notifications/member_message_sheet.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// The chips, in the console's order (`STATUS_OPTIONS` in
/// `components/members/member-search.tsx`). `null` leads because it is the
/// unfiltered list; Archived trails because it is the one option that widens
/// rather than narrows.
const List<MemberListFilter?> _filterChips = <MemberListFilter?>[
  null,
  MemberListFilter.active,
  MemberListFilter.expiring,
  MemberListFilter.expired,
  MemberListFilter.frozen,
  MemberListFilter.dues,
  MemberListFilter.left,
  MemberListFilter.archived,
];

/// The widget key for one chip, so a test can tap "Archived" by name.
Key memberFilterChipKey(MemberListFilter? filter) =>
    ValueKey<String>('member-filter-${filter?.wire ?? 'all'}');

/// `StaffDestination.id` of the Members destination. Spelled here, not read
/// from `staff_destinations.dart`, which imports this screen. The tests in
/// `active_staff_destination_test.dart` and `member_list_app_state_test.dart`
/// select it by this id, so a rename fails a test rather than silently
/// stopping the refresh.
const String _membersDestinationId = 'members';

class MemberListScreen extends ConsumerStatefulWidget {
  const MemberListScreen({super.key});

  @override
  ConsumerState<MemberListScreen> createState() => _MemberListScreenState();
}

class _MemberListScreenState extends ConsumerState<MemberListScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();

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
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) {
      return;
    }
    final double remaining =
        _scroll.position.maxScrollExtent - _scroll.position.pixels;
    // Fetch before the list actually ends, so a scroll does not stop dead
    // waiting for a round trip. `loadMore` is a no-op when there is nothing
    // more or a fetch is already running, so firing early is cheap.
    if (remaining < 400) {
      ref.read(memberListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final MemberListQuery query = ref.watch(memberQueryProvider);
    final AsyncValue<MemberListState> listing = ref.watch(memberListProvider);
    // UX only. Role gating hides a button; RLS is what refuses, and its
    // refusal is always rendered (CLAUDE.md, "Role gates the shell, RLS gates
    // the data").
    final Set<StaffCapability> capabilities = ref.watch(
      staffCapabilitiesProvider,
    );
    // The console's "Add member" (`members.edit`).
    final bool canRegister = capabilities.contains(
      StaffCapability.editMembers,
    );
    // The desk's real path: chase this month's dues straight off the list,
    // without opening a record it does not need to read. Same gate as the
    // profile's own action, and `member_message_target` refuses a trainer
    // independently.
    final bool canSendMessage = capabilities.contains(
      StaffCapability.sendMemberMessage,
    );
    // Owner and manager, as the RPCs themselves say. UX only.
    final bool canBulkInvite = capabilities.contains(
      StaffCapability.bulkInviteToApp,
    );

    // The shell keeps this screen mounted behind the other destinations, so
    // the chips and the adoption line below would otherwise be whatever they
    // were the first time they were read. Coming back to Members is the
    // moment the desk next looks at them: read them again. Only the change
    // *to* active counts, so the first build (and a screen mounted outside
    // the shell) does not double-fetch.
    ref.listen<bool>(
      activeStaffDestinationProvider.select(
        (String id) => id == _membersDestinationId,
      ),
      (bool? wasActive, bool isActive) {
        if (isActive && wasActive == false) {
          _refreshAppState();
        }
      },
    );

    // An append that failed has to be said out loud: a list that silently
    // stops growing is indistinguishable from one that has ended.
    ref.listen<AsyncValue<MemberListState>>(memberListProvider, (
      AsyncValue<MemberListState>? previous,
      AsyncValue<MemberListState> next,
    ) {
      final failure = next.value?.appendFailure;
      if (failure != null && failure != previous?.value?.appendFailure) {
        showFailureSnackBar(
          context,
          failure,
          // A refusal repeats identically, and offering the retry implies the
          // desk did something wrong rather than that the role or branch
          // assignment is the problem.
          onRetry: failure.isRefusal
              ? null
              : () => ref.read(memberListProvider.notifier).loadMore(),
        );
      }
    });

    return Scaffold(
      body: Column(
        children: <Widget>[
          _SearchField(
            controller: _search,
            onSubmitted: (String value) =>
                ref.read(memberQueryProvider.notifier).setQuery(value),
            trailing: canBulkInvite
                ? _MoreMenu(
                    onInviteToApp: () => showBulkAppInviteSheet(context),
                  )
                : null,
          ),
          _StatusChips(
            selected: query.status,
            onSelected: (MemberListFilter? filter) =>
                ref.read(memberQueryProvider.notifier).setStatus(filter),
          ),
          const _AppAdoptionLine(),
          _CountLine(listing: listing),
          Expanded(
            child: RefreshIndicator(
              // Pull-to-refresh is the desk saying "show me now", and "who is
              // on the app" is half of what this list shows: re-read it with
              // the rows, not just the rows.
              onRefresh: () {
                _refreshAppState();
                return ref.read(memberListProvider.notifier).refresh();
              },
              child: AsyncValueView<MemberListState>(
                value: listing,
                onRetry: () => ref.invalidate(memberListProvider),
                isEmpty: (MemberListState state) => state.rows.isEmpty,
                // The console's two empty copies, kept apart for the same
                // reason it keeps them apart: "nobody matched" and "nobody
                // yet" call for different next actions.
                emptyMessage: query.q.isNotEmpty || query.status != null
                    ? 'No members match. Try a shorter phone prefix or clear '
                          'the filters.'
                    : 'No members yet. Register the first member and they '
                          'will show up here.',
                emptyAction: query.q.isNotEmpty || query.status != null
                    ? FilledButton.tonal(
                        onPressed: _clearFilters,
                        child: const Text('Clear search and filters'),
                      )
                    : canRegister
                    ? FilledButton.tonal(
                        onPressed: () => _openRegister(context),
                        child: const Text('Register a member'),
                      )
                    : null,
                data: (MemberListState state) {
                  // One signing round trip for the page, not one per row.
                  final photoUrls =
                      ref
                          .watch(
                            memberPhotoUrlsProvider(
                              MemberPhotoPaths(
                                state.rows.map(
                                  (MemberOverview m) => m.photoPath,
                                ),
                              ),
                            ),
                          )
                          .value ??
                      const <String, String>{};
                  // Who is on the app, a chunk of the list at a time.
                  final Map<String, MemberAppState> appState = _watchAppState(
                    ref,
                    state.rows,
                  );
                  return ListView.separated(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: state.rows.length + (state.loadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      indent: Brand.spaceMd + 44 + Brand.spaceMd,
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
                      final MemberOverview row = state.rows[index];
                      return MemberTile(
                        member: row,
                        photoUrl: photoUrls[row.photoPath],
                        appState: appState[row.id],
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                MemberDetailScreen(memberId: row.id),
                          ),
                        ),
                        onSendMessage: !canSendMessage
                            ? null
                            : () => showMemberMessageSheet(
                                context,
                                memberId: row.id,
                                fullName: row.fullName,
                              ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      // Docked, not floating: a member's status, dues and expiry all live down
      // the right-hand edge, which is precisely where an extended FAB parks.
      bottomNavigationBar: canRegister
          ? DockedAction(
              label: 'Register',
              icon: Icons.person_add_alt,
              onPressed: () => _openRegister(context),
            )
          : null,
    );
  }

  void _clearFilters() {
    _search.clear();
    ref.read(memberQueryProvider.notifier)
      ..setQuery('')
      ..setStatus(null);
  }

  /// Re-reads the "On app" / "Invited" chips and the adoption line. Both stay
  /// on screen with what they had until the new answer lands (`.value` keeps
  /// the previous data while a provider reloads), so nothing blanks.
  void _refreshAppState() {
    ref.invalidate(memberAppStateProvider);
    ref.invalidate(memberAppAdoptionProvider);
  }

  Future<void> _openRegister(BuildContext context) async {
    await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const RegisterMemberScreen()),
    );
    if (!mounted) {
      return;
    }
    // A registration that landed is a row this list does not have yet.
    await ref.read(memberListProvider.notifier).refresh();
    ref.invalidate(memberStatusCountsProvider);
  }
}

/// Invite state for the rows on screen, merged from one query per chunk so the
/// `in (...)` filter never grows with how far the desk has scrolled. A chunk
/// that has not loaded, or failed, simply has no chips.
Map<String, MemberAppState> _watchAppState(
  WidgetRef ref,
  List<MemberOverview> rows,
) {
  final Map<String, MemberAppState> merged = <String, MemberAppState>{};
  for (int i = 0; i < rows.length; i += kAppStateChunk) {
    final MemberIdSet chunk = MemberIdSet(
      rows
          .sublist(i, math.min(i + kAppStateChunk, rows.length))
          .map((MemberOverview m) => m.id),
    );
    merged.addAll(
      ref.watch(memberAppStateProvider(chunk)).value ??
          const <String, MemberAppState>{},
    );
  }
  return merged;
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onSubmitted,
    this.trailing,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  /// Sits beside the box -- the overflow for what only some roles may do.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        Brand.spaceSm,
      ),
      // Rebuilds on typing so the clear button appears as soon as there is
      // something to clear, not only after the next submit.
      child: Row(
        children: <Widget>[
          Expanded(
            child: ListenableBuilder(
              listenable: controller,
              builder: (BuildContext context, _) => TextField(
                key: const ValueKey<String>('member-search'),
                controller: controller,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  // The console's placeholder, and the three things the
                  // repository's `or()` actually matches on.
                  hintText: 'Phone, name, or member code',
                  suffixIcon: controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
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
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// The overflow beside the search box: what an owner or manager can do to the
/// whole list rather than to one member.
class _MoreMenu extends StatelessWidget {
  const _MoreMenu({required this.onInviteToApp});

  final VoidCallback onInviteToApp;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_ListAction>(
      key: const ValueKey<String>('member-list-more'),
      tooltip: 'More',
      onSelected: (_ListAction action) => switch (action) {
        _ListAction.inviteToApp => onInviteToApp(),
      },
      itemBuilder: (BuildContext context) =>
          const <PopupMenuEntry<_ListAction>>[
            PopupMenuItem<_ListAction>(
              key: ValueKey<String>('member-list-invite-to-app'),
              value: _ListAction.inviteToApp,
              child: ListTile(
                leading: Icon(Icons.group_add_outlined),
                title: Text('Invite to app'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
    );
  }
}

enum _ListAction { inviteToApp }

/// "Member app (active members): 12 signed in · 3 invited, not signed in yet ·
/// 40 not invited", verbatim from the console's `AppAdoptionLine`. Absent until
/// it loads, and absent if it fails: a courtesy line, not the list.
class _AppAdoptionLine extends ConsumerWidget {
  const _AppAdoptionLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppAdoption? adoption = ref.watch(memberAppAdoptionProvider).value;
    if (adoption == null) {
      return const SizedBox.shrink();
    }
    final ThemeData theme = Theme.of(context);
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    final TextStyle? strong = muted?.copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      key: const ValueKey<String>('member-app-adoption'),
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        0,
      ),
      child: Text.rich(
        TextSpan(
          style: muted,
          children: <InlineSpan>[
            const TextSpan(text: 'Member app (active members): '),
            TextSpan(text: '${adoption.signedIn}', style: strong),
            const TextSpan(text: ' signed in · '),
            TextSpan(text: '${adoption.invitedWaiting}', style: strong),
            TextSpan(
              text:
                  ' invited, not signed in yet · ${adoption.notInvited} not '
                  'invited',
            ),
          ],
        ),
      ),
    );
  }
}

/// The filter row and the only place the status counts are shown: each chip
/// carries its own number, so there is no separate summary strip repeating the
/// same five facts. `expiring` is a subset of `active`, not a sixth bucket.
/// A failed count read just drops the numbers; the chips still filter.
class _StatusChips extends ConsumerWidget {
  const _StatusChips({required this.selected, required this.onSelected});

  final MemberListFilter? selected;
  final ValueChanged<MemberListFilter?> onSelected;

  static int? _countFor(MemberListFilter? filter, MemberStatusCounts? c) {
    if (c == null) {
      return null;
    }
    return switch (filter) {
      MemberListFilter.active => c.active,
      MemberListFilter.expiring => c.expiring,
      MemberListFilter.expired => c.expired,
      MemberListFilter.frozen => c.frozen,
      MemberListFilter.dues => c.withDues,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MemberStatusCounts? counts = ref
        .watch(memberStatusCountsProvider)
        .value;
    final TextTheme text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: Brand.spaceMd),
      child: Row(
        children: <Widget>[
          for (final MemberListFilter? filter in _filterChips)
            Padding(
              padding: const EdgeInsets.only(right: Brand.spaceSm),
              child: FilterChip(
                key: memberFilterChipKey(filter),
                showCheckmark: false,
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(memberListFilterLabel(filter)),
                    if (_countFor(filter, counts) case final int n) ...<Widget>[
                      const SizedBox(width: Brand.spaceXs + 2),
                      Text(
                        '$n',
                        style: text.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                selected: filter == selected,
                onSelected: (_) => onSelected(filter),
              ),
            ),
        ],
      ),
    );
  }
}

/// One results line under the filters. Fixed height so the list does not jump
/// when it appears.
class _CountLine extends StatelessWidget {
  const _CountLine({required this.listing});

  final AsyncValue<MemberListState> listing;

  @override
  Widget build(BuildContext context) {
    final MemberListState? state = listing.value;
    String? label;
    if (state != null && state.rows.isNotEmpty) {
      // Both numbers, because "25" alone does not say whether the desk is
      // looking at the whole filter or the first page of it.
      label = state.hasMore
          ? '${state.rows.length} of ${state.total}'
          : '${state.total} member${state.total == 1 ? '' : 's'}';
    }
    return Container(
      height: 32,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: Brand.spaceMd),
      child: label == null
          ? null
          : Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
    );
  }
}

/// One member on the list: three lines, one job each.
///
///  1. who: name, with the status mark on the right edge;
///  2. identity: code and phone, secondary, with the app chip beside them
///     and when they last came in on the right edge -- or on a line of its
///     own where the row is too narrow to hold both;
///  3. plan: name (the only part that may be cut) and when it ends, with the
///     amount owed on the right edge, shown only when something is owed.
class MemberTile extends StatelessWidget {
  const MemberTile({
    required this.member,
    this.photoUrl,
    this.onTap,
    this.onSendMessage,
    this.today,
    this.appState,
    super.key,
  });

  final MemberOverview member;

  /// The org's today, for "last visit". Defaults to `todayInOrgTimezone()`;
  /// passed only by a test that needs a fixed day.
  final DateTime? today;

  /// Whether this member has been invited to, or signed in to, the member app.
  /// Null when unknown (still loading, or the read failed): no chip.
  final MemberAppState? appState;

  /// Signed by the list in one round trip for the whole page -- see
  /// `memberPhotoUrlsProvider`. Null is a member with no photo, or a photo
  /// that could not be signed; both render as initials.
  final String? photoUrl;
  final VoidCallback? onTap;

  /// Texting a member is a one-tap action from the list, for the same reason
  /// dialling a walk-in is (`visitor_tile.dart`): the desk works the list, not
  /// the record. Null hides it -- the capability is checked by the caller.
  final VoidCallback? onSendMessage;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextTheme text = theme.textTheme;
    final TextStyle? muted = text.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.only(
            left: Brand.spaceMd,
            top: Brand.spaceSm + Brand.spaceXs,
            bottom: Brand.spaceSm + Brand.spaceXs,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              // The face is the fastest identification at a counter.
              MemberAvatar(fullName: member.fullName, signedUrl: photoUrl),
              const SizedBox(width: Brand.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: Text(
                            member.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: Brand.spaceSm),
                        Flexible(
                          flex: 2,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: MemberStatusMark(
                              status: member.status,
                              daysToExpiry: member.daysToExpiry,
                              membershipStatus: member.membershipStatus,
                              hasMembershipHistory: member.hasMembershipHistory,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    // A `Wrap`, not a `Row`: identity, the app chip and the
                    // last visit do not all fit across a phone, and a cut
                    // phone number is worse than a fourth line. Full width so
                    // the last visit reaches the right edge when it fits.
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: Brand.spaceSm,
                        children: <Widget>[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  // Only ever seen under the Archived chip,
                                  // where it says why these rows are missing
                                  // from every other view.
                                  '${member.memberCode} · ${member.phone}'
                                  '${member.isArchived ? ' · Archived' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: muted,
                                ),
                              ),
                              if (appState != null &&
                                  (appState!.isOnApp ||
                                      appState!.isInvited)) ...<Widget>[
                                const SizedBox(width: Brand.spaceSm),
                                _AppChip(state: appState!),
                              ],
                            ],
                          ),
                          // "Gone quiet" is what a desk scans a list for, and
                          // the console's Last visit column answers it the
                          // same way.
                          Text(
                            _lastVisitText(member, today),
                            key: ValueKey<String>(
                              'member-last-visit-${member.id}',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: muted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    // Split so the plan name is the only thing that can be
                    // cut: the date is the half that answers "do they need to
                    // renew".
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  _planName(member),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: muted,
                                ),
                              ),
                              Text(
                                _planTail(member),
                                maxLines: 1,
                                style: muted,
                              ),
                            ],
                          ),
                        ),
                        if (member.hasDues) ...<Widget>[
                          const SizedBox(width: Brand.spaceSm),
                          Text(
                            // Money is integer paisa everywhere but here, the
                            // render boundary (CLAUDE.md).
                            'Due ${formatMoney(member.duePaisa)}',
                            maxLines: 1,
                            style: text.labelMedium?.copyWith(
                              color: scheme.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (onSendMessage != null)
                IconButton(
                  key: ValueKey<String>('member-send-sms-${member.id}'),
                  onPressed: onSendMessage,
                  icon: const Icon(Icons.sms_outlined),
                  tooltip: 'Send ${member.fullName} an SMS',
                  // 48dp target, flush to the edge so the status and dues
                  // above it keep one right margin.
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                )
              else
                const SizedBox(width: Brand.spaceMd),
            ],
          ),
        ),
      ),
    );
  }

  /// "Last visit Yesterday" -- the console's wording, against the org's own
  /// today so a phone in another timezone cannot move it.
  static String _lastVisitText(MemberOverview member, DateTime? today) {
    final LastVisit visit = lastVisitLabel(
      member.lastVisitOn,
      today ?? todayInOrgTimezone(),
    );
    return 'Last visit ${visit.label}';
  }

  /// The part that may be truncated: the plan's own name.
  static String _planName(MemberOverview member) =>
      member.currentPlanName ?? 'No plan';

  /// The part that must survive: when it ends, or what is left of it.
  static String _planTail(MemberOverview member) {
    if (member.currentPlanName == null) {
      return '';
    }
    final DateTime? ends = member.membershipEndDate;
    if (ends != null) {
      // A `date` column: formatted with no timezone shift, because a calendar
      // day moved by an offset is simply the wrong day (see plain_date.dart).
      return ' · ends ${formatPlainDate(ends)}';
    }
    final int? sessions = member.sessionsRemaining;
    if (sessions != null) {
      return ' · $sessions sessions left';
    }
    return ' · no end date';
  }
}

/// "On app" or "Invited", beside the member's code and phone. Console:
/// the two badges in `members-table.tsx`.
class _AppChip extends StatelessWidget {
  const _AppChip({required this.state});

  final MemberAppState state;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool onApp = state.isOnApp;
    final String label = onApp ? 'On app' : 'Invited';
    final DateTime? when = onApp ? state.firstLoginAt : state.invitedAt;
    return Tooltip(
      // The console's titles.
      message: onApp
          ? 'Signed in to the app ${formatDate(when!)}'
          : 'App invite sent ${formatDate(when!)}, not signed in yet',
      child: Container(
        key: ValueKey<String>(onApp ? 'member-on-app' : 'member-invited'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(
          // "On app" is filled, "Invited" is an outline: the console's
          // secondary and outline badges.
          color: onApp ? scheme.secondaryContainer : null,
          border: onApp ? null : Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(Brand.radiusLarge),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: onApp
                ? scheme.onSecondaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
