// The staff shell: chrome, navigation, and branch scope for every staff
// role.
//
// STRUCTURE, AND WHY
//
// A side menu ([StaffDrawer]) that lists every destination the role is offered,
// plus a bottom [NavigationBar] holding the first four of them. Both are driven
// off the single declarative list in `staff_destinations.dart` (the Dart
// analogue of the console's `nav-items.ts`). Adding a destination is one entry
// in that list.
//
// The shell used to be a bar plus a "More" overflow sheet. That was chosen over
// a drawer while the daily surface was three or four screens at a counter,
// often one-handed with a phone in the other hand -- a drawer puts every one
// of them behind a gesture and a second tap, and hides which screen you are
// on. It stopped fitting when the target grew to ~19 destinations with Who
// came, Cards, Requests, Staff and Phone still to land, and on 2026-12-10 the
// owner asked for a top-left menu button that opens a sidebar, with a tap on
// an item closing the sidebar and opening that screen. The bar stays for the
// four counter screens, so the daily work is still one tap at thumb reach;
// everything else, and those four too, is in the menu. It degrades correctly
// by role without any per-role layout: a trainer sees two destinations, a
// manager sees seven.
//
// When the screen on display is not one of the bar's four (Settings, say, or
// Check-in), the bar is not drawn. `NavigationBar` has no "nothing selected"
// -- it asserts on it -- and parking the highlight on a tab the user is not
// on is worse than no highlight. The menu is how you move from there.
//
// Which destination is on screen is Riverpod state
// (`active_staff_destination.dart`), so a polling screen can tell whether it is
// the visible one; the shell is its only writer and derives what to show from
// it.
//
// Destinations are shell state rather than nested go_router routes.
// `lib/app/router.dart` says its redirect is "the ONLY place auth/role
// navigation is decided", and it lands every staff principal on exactly
// `/staff`. Giving each tab a URL would need `/staff` to redirect onward to
// whichever tab the role can see, putting a second, role-dependent
// navigation decision beside the guard — and no single child path is granted
// to all four roles, so that redirect could not be written without a loop.
// Deep links into a specific staff screen (from a push notification, Phase 3)
// are the reason to revisit this; they are not needed yet.
//
// Role filtering here is UX only. See `staff_capabilities.dart`.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/common/motion.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/branch_switcher.dart';
import 'package:logfitness_flutter/features/staff/staff_add_actions.dart';
import 'package:logfitness_flutter/features/staff/staff_badge_refresh.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_destinations.dart';
import 'package:logfitness_flutter/features/staff/staff_permissions.dart';
import 'package:logfitness_flutter/features/staff/staff_drawer.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/features/staff/staff_placeholder_screen.dart';

const Key staffNavigationBarKey = Key('staff-navigation-bar');
const Key staffAddButtonKey = Key('staff-add-button');
const Key staffAddMemberKey = Key('staff-add-member');
const Key staffAddVisitorKey = Key('staff-add-visitor');

/// Taller than [kToolbarHeight], which crowds a title over a subtitle.
const double _toolbarHeight = 72;

/// Puts a 24 px glyph, centred in its 48 px button, on the screens' own
/// [Brand.spaceMd] content gutter -- the menu button on the left and the last
/// action on the right.
const double _barButtonInset = Brand.spaceXs;

/// The destinations offered as buttons on the right of the app bar, in order.
const List<String> _appBarActionIds = <String>['requests', 'check-in'];

/// Between the "+" button's 48 px tap target and its 40 px circle.
const double _addCircleInset = 4;

/// Key for the app bar button that opens destination [id].
Key staffAppBarActionKey(String id) => Key('staff-appbar-$id');

/// Key for the bottom-bar entry belonging to [id]. The side menu's items are
/// keyed separately -- see [staffDrawerItemKey] -- so a test can tell which of
/// the two it is looking at.
Key staffDestinationKey(String id) => Key('staff-nav-$id');

/// Root shell for staff roles (`front_desk`, `trainer`, `manager`, `owner`).
class StaffShell extends ConsumerWidget {
  const StaffShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(staffRoleProvider);
    Future<void> signOut() =>
        ref.read(authControllerProvider.notifier).signOut();

    // No staff role means the principal has not resolved yet, or the router
    // misrouted a non-staff session here. Fail closed on the role rather than
    // on the destination list: Settings requires no capability, so an
    // unresolved session would otherwise be shown a one-item shell as though
    // it belonged.
    if (role == null) {
      // Still a menu button and a drawer -- with no destinations, so the only
      // things in it are Sign out and the header. Dropping the drawer here
      // would leave a session that cannot resolve with no way out.
      return Scaffold(
        appBar: const _StaffAppBar(),
        drawer: StaffDrawer(
          destinations: const <StaffDestination>[],
          selected: null,
          onSelected: (_) {},
          onSignOut: signOut,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final capabilities = ref.watch(staffCapabilitiesProvider);
    final visible = destinationsFor(
      capabilities,
      from: ref.watch(staffDestinationsProvider),
    );
    // An id that is not in the list -- the role changed underneath it -- is
    // shown as the first destination; `ActiveStaffDestination` starts over on
    // a role change, so the two agree again on the next build.
    final String activeId = ref.watch(activeStaffDestinationProvider);
    final int index = visible
        .indexWhere((StaffDestination d) => d.id == activeId)
        .clamp(0, visible.length - 1);
    final primary = primaryDestinations(visible);
    final selected = visible[index];

    // No bar when there is nothing to navigate between -- NavigationBar
    // asserts on fewer than two destinations, and no role in PLANNING.md §4
    // is that narrow today but the assert is not worth risking on the next
    // one -- and none when the screen on display is not one of the bar's own
    // (see the header: the bar cannot highlight "nothing").
    final bool showBar = primary.length >= 2 && primary.contains(selected);

    // The app bar's buttons: only what this role is offered, and not the
    // screen already on display. The Check-in one is a shortcut to checking
    // someone in, so a role that may only read the history does not get it.
    final actions = <StaffDestination>[
      for (final String id in _appBarActionIds)
        for (final StaffDestination d in visible)
          if (d.id == id &&
              d != selected &&
              (id != 'check-in' ||
                  capabilities.contains(StaffCapability.checkIn)))
            d,
    ];

    // A count on a destination the bar is not showing is invisible unless the
    // menu button says so: the menu-only ones, and -- while the bar is hidden
    // -- all of them. Not the ones with an app bar button, which shows its own
    // count.
    final bool menuHasCount = visible
        .where(
          (StaffDestination d) =>
              !_appBarActionIds.contains(d.id) &&
              (!showBar || !primary.contains(d)),
        )
        .any((StaffDestination d) => staffDestinationHasBadge(ref, d));
    void select(StaffDestination destination) => ref
        .read(activeStaffDestinationProvider.notifier)
        .select(destination.id);
    // The bar and the menu answer a tap in the hand.
    void tapped(StaffDestination destination) {
      unawaited(HapticFeedback.selectionClick());
      select(destination);
    }

    // Badge counts refresh when the menu opens, on resume and on a slow
    // poll (`staff_badge_refresh.dart`); the screens' own polls only run
    // while they are on screen.
    return StaffBadgeRefresher(
      child: Scaffold(
        onDrawerChanged: (bool opened) {
          if (opened) {
            refreshStaffBadges(ref);
            // An owner's edit to this person's role shows up by the next
            // time they open the menu.
            refreshStaffPermissions(ref);
          }
        },
        appBar: _StaffAppBar(
          title: selected.label,
          menuHasCount: menuHasCount,
          actions: actions,
          onSelected: select,
        ),
        drawer: StaffDrawer(
          destinations: visible,
          selected: selected,
          // The drawer has already started closing by the time this runs.
          onSelected: tapped,
          onSignOut: signOut,
        ),
        // IndexedStack rather than a single child so a half-typed member search
        // survives a trip to Collection and back. At ~19 destinations this
        // keeps every visited screen alive; that is the point, and it is also
        // the thing to watch if a screen turns out to hold something heavy.
        body: SafeArea(
          // Fades the arriving screen in. Only opacity changes: the stack and
          // every screen in it stay as they were.
          child: FadeIn(
            trigger: selected.id,
            child: IndexedStack(
              index: index,
              children: <Widget>[
                for (final (int i, StaffDestination destination)
                    in visible.indexed)
                  // Only the destination on screen may own a Hero.
                  //
                  // IndexedStack keeps every visited destination mounted, which is
                  // what makes a half-typed search survive a trip to Collection --
                  // but it also puts every destination's Scaffold in one route
                  // subtree at once. Two of them with a FloatingActionButton then
                  // carry the same default hero tag, and Flutter asserts
                  // "multiple heroes share the same tag". It throws in the running
                  // app, not only under test.
                  //
                  // Three screens hit this independently and each fixed it with
                  // its own `heroTag`, which works and does not scale: the fourth
                  // screen to grow a FAB would hit it again, and the failure is a
                  // hard assert rather than a visual glitch. Disabling heroes in
                  // the destinations that are not on screen fixes it once, for
                  // every screen, including ones not written yet. The explicit
                  // tags stay as they are -- they cost nothing and they document
                  // the intent at the call site.
                  HeroMode(
                    enabled: i == index,
                    child:
                        destination.builder?.call() ??
                        StaffPlaceholderScreen(destination: destination),
                  ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: !showBar
            ? null
            : NavigationBar(
                key: staffNavigationBarKey,
                selectedIndex: primary.indexOf(selected),
                onDestinationSelected: (int i) => tapped(primary[i]),
                destinations: <Widget>[
                  for (final StaffDestination destination in primary)
                    NavigationDestination(
                      key: staffDestinationKey(destination.id),
                      icon: staffDestinationIcon(
                        ref,
                        destination,
                        destination.icon,
                      ),
                      selectedIcon: staffDestinationIcon(
                        ref,
                        destination,
                        destination.selectedIcon,
                      ),
                      label: destination.label,
                    ),
                ],
              ),
      ),
    );
  }
}

/// Chrome shared by every destination: the menu button, which screen this is,
/// whose gym or branch it is showing, the buttons for [_appBarActionIds] and
/// the "+" ([_AddButton]).
///
/// The branch switcher and Sign out are in the menu ([StaffDrawer]), not here:
/// a switcher and a sign-out icon on the right left the title no room at
/// 320 px. The person and their role are in the menu header, so they are not
/// repeated here.
class _StaffAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const _StaffAppBar({
    this.title,
    this.menuHasCount = false,
    this.actions = const <StaffDestination>[],
    this.onSelected,
  });

  final String? title;

  /// Whether a destination the bar is not showing has a count, so the menu
  /// button should say there is something behind it.
  final bool menuHasCount;

  /// The destinations to offer as buttons on the right.
  final List<StaffDestination> actions;

  final ValueChanged<StaffDestination>? onSelected;

  @override
  Size get preferredSize => const Size.fromHeight(_toolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final role = ref.watch(staffRoleProvider);

    // Which branch the screen below is showing. The lists filter by this scope
    // and say nothing of it themselves, so without the label a manager of
    // several branches cannot tell whose members they are reading. When there
    // is no choice -- a single-branch gym -- the gym's own name is shown.
    final bool offered = ref.watch(branchSwitcherOfferedProvider);
    final display = offered || role == null
        ? null
        : ref.watch(staffDisplayProvider);
    String? subtitle = offered
        ? branchScopeLabel(
            ref.watch(branchScopeProvider),
            ref.watch(branchNamesProvider),
          )
        : display?.value?.orgName;
    // Hold the line while the name is on its way, so the title does not jump
    // up when it lands.
    if ((subtitle == null || subtitle.isEmpty) &&
        (role == null || (display?.isLoading ?? false))) {
      subtitle = ' ';
    }

    final Set<StaffCapability> capabilities = ref.watch(
      staffCapabilitiesProvider,
    );
    final bool addMember = canAddMember(capabilities);
    final bool addVisitor = canAddVisitor(capabilities);
    final bool showAdd = addMember || addVisitor;

    const Widget menuIcon = Icon(Icons.menu);
    return AppBar(
      toolbarHeight: _toolbarHeight,
      leadingWidth: _barButtonInset + kMinInteractiveDimension,
      // An explicit button rather than the implied `DrawerButton`: the owner
      // asked for a "menu" button, and the implied one is announced as
      // "Open navigation menu" and drawn as a different glyph.
      leading: Padding(
        padding: const EdgeInsets.only(left: _barButtonInset),
        child: Center(
          child: IconButton(
            key: staffMenuButtonKey,
            icon: menuHasCount
                ? const Badge(smallSize: 8, child: menuIcon)
                : menuIcon,
            tooltip: 'Menu',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      titleSpacing: Brand.spaceSm,
      // The "+" is a filled circle, so it is its edge, not its glyph, that
      // sits on the gutter.
      actionsPadding: EdgeInsets.only(
        right: showAdd ? Brand.spaceMd - _addCircleInset : _barButtonInset,
      ),
      actions: <Widget>[
        for (final StaffDestination destination in actions)
          IconButton(
            key: staffAppBarActionKey(destination.id),
            icon: staffDestinationIcon(ref, destination, destination.icon),
            tooltip: destination.label,
            onPressed: () => onSelected?.call(destination),
          ),
        if (showAdd) _AddButton(member: addMember, visitor: addVisitor),
      ],
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title ?? 'Staff',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge,
          ),
          if (subtitle != null && subtitle.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Brand.spaceXs / 2),
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The bar's primary action: a menu of what can be added, or -- for a role
/// that may add only one of the two -- that one, straight away.
class _AddButton extends StatelessWidget {
  const _AddButton({required this.member, required this.visitor});

  final bool member;
  final bool visitor;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final ButtonStyle style = IconButton.styleFrom(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      minimumSize: const Size.square(kMinInteractiveDimension - 8),
      tapTargetSize: MaterialTapTargetSize.padded,
    );
    const Widget icon = Icon(Icons.add);

    if (!member || !visitor) {
      return IconButton(
        key: staffAddButtonKey,
        icon: icon,
        tooltip: 'Add',
        style: style,
        onPressed: () => unawaited(
          member ? openRegisterMember(context) : openLogVisitor(context),
        ),
      );
    }
    // The same menu as the lists' filter button, hung under the bar.
    return PopupMenuButton<Future<void> Function(BuildContext)>(
      key: staffAddButtonKey,
      icon: icon,
      tooltip: 'Add',
      style: style,
      position: PopupMenuPosition.under,
      onSelected: (Future<void> Function(BuildContext) open) {
        unawaited(HapticFeedback.selectionClick());
        unawaited(open(context));
      },
      itemBuilder: (_) =>
          const <PopupMenuEntry<Future<void> Function(BuildContext)>>[
            PopupMenuItem<Future<void> Function(BuildContext)>(
              key: staffAddMemberKey,
              value: openRegisterMember,
              child: ListTile(
                leading: Icon(Icons.person_add_alt),
                title: Text('Register member'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem<Future<void> Function(BuildContext)>(
              key: staffAddVisitorKey,
              value: openLogVisitor,
              child: ListTile(
                leading: Icon(Icons.meeting_room_outlined),
                title: Text('Log walk-in'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
    );
  }
}
