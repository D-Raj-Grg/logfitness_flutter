// The staff shell's side menu: every destination the signed-in role is
// offered, who is signed in, which branch is in scope, and the way out.
//
// WHY A DRAWER, AND WHY IT SITS BESIDE THE BOTTOM BAR
//
// The shell used to be a bottom bar plus a "More" sheet. That stopped working
// when the destination list grew past what a bar and one overflow sheet can
// hold (Who came, Cards, Requests, Staff and Phone are all on their way), so
// the owner (2026-12-10) asked for a top-left menu button that opens a
// sidebar, with a tap on an item closing the sidebar by itself and opening
// that screen. This is that sidebar: a Material 3 [NavigationDrawer] listing
// *every* visible destination, grouped by [StaffDestination.group].
//
// The bottom bar stays, for the first four destinations only -- the counter's
// daily screens, at thumb reach. Those four are in the drawer too: the drawer
// is the complete list, the bar is a shortcut into it.
//
// The drawer is handed the destinations it should list rather than reading
// the role itself. Role filtering stays the shell's single decision
// (`destinationsFor`), and a test can hand the drawer a list with a badge on
// it without having to fake a role that happens to produce one.
//
// Everything here is UX, not access control; see `staff_capabilities.dart`.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/features/staff/branch_switcher.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_destinations.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';

/// The [NavigationDrawer] itself.
const Key staffDrawerKey = ValueKey<String>('staff-drawer');

/// The app bar's top-left button that opens the drawer.
const Key staffMenuButtonKey = ValueKey<String>('staff-menu-button');

/// The "Sign out" row pinned at the bottom of the drawer.
const Key staffDrawerSignOutKey = ValueKey<String>('staff-drawer-sign-out');

/// Key for the drawer item belonging to the destination with [id].
Key staffDrawerItemKey(String id) => ValueKey<String>('drawer-$id');

/// A destination tile's own horizontal padding, the [NavigationDrawer]
/// default.
const double _tilePadding = Brand.spaceMd - Brand.spaceXs;

/// Where a tile's icon starts: its padding plus 16 of inset. The header and
/// the section labels start here too, so everything lines up.
const double _contentInset = _tilePadding + Brand.spaceMd;

/// [icon] for [destination], wearing its count badge when
/// [StaffDestination.badge] yields a positive number.
///
/// Shared by the drawer and the bottom bar so a destination that is on both
/// shows the same count on both. Must be called while building a widget that
/// owns [ref]: the hook may `ref.watch`, and the badge follows what it
/// watches.
Widget staffDestinationIcon(
  WidgetRef ref,
  StaffDestination destination,
  IconData icon,
) {
  final int count = destination.badge?.call(ref) ?? 0;
  final Icon glyph = Icon(icon);
  return count > 0 ? Badge.count(count: count, child: glyph) : glyph;
}

/// The side menu. Place it in `Scaffold.drawer`.
class StaffDrawer extends ConsumerWidget {
  const StaffDrawer({
    super.key,
    required this.destinations,
    required this.selected,
    required this.onSelected,
    required this.onSignOut,
  });

  /// What to list: the destinations the signed-in role is offered. Empty is
  /// valid (a session whose role has not resolved yet) and leaves the header
  /// and Sign out, which is the way out of a shell that cannot resolve.
  final List<StaffDestination> destinations;

  /// The destination on screen, highlighted in the list. `null` for none.
  final StaffDestination? selected;

  /// Called after the drawer has started closing, with the tapped
  /// destination. The drawer does not hold the selection; the shell does.
  final ValueChanged<StaffDestination> onSelected;

  /// Signs the session out. Called after the drawer has started closing.
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The sections, in [StaffDestinationGroup] order; a group with nothing in
    // it is not drawn. [NavigationDrawer] numbers only its destination
    // children, in the order they appear, so `flat` *is* the index space of
    // `selectedIndex` and `onDestinationSelected` -- which is not
    // `destinations` order when groups interleave in the master list.
    final Map<StaffDestinationGroup, List<StaffDestination>> sections =
        <StaffDestinationGroup, List<StaffDestination>>{
          for (final StaffDestinationGroup group
              in StaffDestinationGroup.values)
            if (destinations.any((StaffDestination d) => d.group == group))
              group: destinations
                  .where((StaffDestination d) => d.group == group)
                  .toList(growable: false),
        };
    final List<StaffDestination> flat = <StaffDestination>[
      for (final List<StaffDestination> items in sections.values) ...items,
    ];

    return NavigationDrawer(
      key: staffDrawerKey,
      selectedIndex: selected == null ? null : flat.indexOf(selected!),
      onDestinationSelected: (int index) {
        // Close first, then switch: the screen changes behind a drawer that
        // is already sliding away, which is what "auto-closes, then opens
        // that screen" looks like. `closeDrawer` rather than a bare
        // `Navigator.pop` because it is a no-op when the drawer is already
        // closing -- a second tap during the animation must not pop the page
        // underneath.
        Scaffold.maybeOf(context)?.closeDrawer();
        onSelected(flat[index]);
      },
      footer: _SignOutFooter(
        onPressed: () {
          Scaffold.maybeOf(context)?.closeDrawer();
          unawaited(onSignOut());
        },
      ),
      children: <Widget>[
        // In the list, not in `header:`, so it scrolls away on a short
        // screen and leaves the room to the destinations. Only Sign out is
        // pinned.
        const _DrawerHeader(),
        for (final MapEntry<StaffDestinationGroup, List<StaffDestination>>
            section
            in sections.entries) ...<Widget>[
          _SectionLabel(section.key.label),
          for (final StaffDestination destination in section.value)
            NavigationDrawerDestination(
              key: staffDrawerItemKey(destination.id),
              icon: staffDestinationIcon(ref, destination, destination.icon),
              selectedIcon: staffDestinationIcon(
                ref,
                destination,
                destination.selectedIcon,
              ),
              label: _TileLabel(destination.label),
            ),
        ],
      ],
    );
  }
}

/// [BranchSwitcher]'s own horizontal padding (`branch_switcher.dart`).
const double _switcherPadding = 12;

/// Gym name, who is signed in and their role, and the branch scope.
class _DrawerHeader extends ConsumerWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);

    // Best-effort, like the app bar: claims identify the staff row by id, so
    // the names need a round trip, and it is chrome rather than content --
    // while it is in flight or has failed the header shows what it has.
    final display = ref.watch(staffDisplayProvider).value;
    final role = ref.watch(staffRoleProvider);
    final String orgName = display?.orgName ?? '';
    final String staffName = display?.fullName ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            _contentInset - _switcherPadding,
            Brand.spaceMd,
            Brand.spaceMd,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(left: _switcherPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      orgName.isEmpty ? 'Gym Tross' : orgName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                    if (staffName.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: Brand.spaceXs),
                        child: Text(
                          staffName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    // A UX convenience for the counter -- it tells someone
                    // why a button they expected is missing -- and not an
                    // access-control statement; RLS decides what this
                    // session can actually do.
                    if (role != null)
                      Text(
                        staffRoleLabel(role),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              // Draws nothing for a session with one branch, so a
              // single-outlet gym sees no control here. It pads itself by
              // [_switcherPadding], which the outer padding above has
              // already given back so its icon lines up with the text.
              const Padding(
                padding: EdgeInsets.only(top: Brand.spaceSm),
                child: BranchSwitcher(),
              ),
            ],
          ),
        ),
        const SizedBox(height: Brand.spaceSm),
        const Divider(indent: _contentInset, endIndent: _contentInset),
      ],
    );
  }
}

/// The widest a tile's label may be, so a long one is cut with an ellipsis.
///
/// [NavigationDrawerDestination] lays its label out in a `Row` with no
/// flexible slot, so a label wider than the drawer overflows its edge instead
/// of wrapping or truncating. The drawer is 304 wide at most and narrower on a
/// phone: 280 less the tile's padding (12 each side) and its icon and gaps
/// (16 + 24 + 12) leaves a little over 200.
const double _maxLabelWidth = 200;

class _TileLabel extends StatelessWidget {
  const _TileLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxLabelWidth),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

/// A section heading inside the list, aligned with the tiles' text.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          _contentInset,
          Brand.spaceMd,
          Brand.spaceMd,
          Brand.spaceSm,
        ),
        child: Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Sign out, pinned under the scrolling list so it is always reachable.
class _SignOutFooter extends StatelessWidget {
  const _SignOutFooter({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // The drawer's own SafeArea covers the top and sides only, so the home
    // indicator inset is this footer's to take.
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Divider(indent: _contentInset, endIndent: _contentInset),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              _tilePadding,
              0,
              _tilePadding,
              Brand.spaceSm,
            ),
            child: ListTile(
              key: staffDrawerSignOutKey,
              shape: const StadiumBorder(),
              leading: const Icon(Icons.logout),
              title: const Text('Sign out'),
              onTap: onPressed,
            ),
          ),
        ],
      ),
    );
  }
}
