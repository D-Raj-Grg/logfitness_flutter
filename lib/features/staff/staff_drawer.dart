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
// that screen. This is that sidebar: a [Drawer] listing *every* visible
// destination, grouped by [StaffDestination.group].
//
// WHY NOT `NavigationDrawer`
//
// Material's [NavigationDrawer] paints its selected pill as an `Ink` on the
// drawer's own `Material`, positioned when it is first painted. When something
// above the selected row changes height later -- the header's names arriving
// from the server -- the pill stays where it was, over the wrong row. Here each
// row paints its own background, so the highlight cannot part from its row.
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

/// The [Drawer] itself.
const Key staffDrawerKey = ValueKey<String>('staff-drawer');

/// The app bar's top-left button that opens the drawer.
const Key staffMenuButtonKey = ValueKey<String>('staff-menu-button');

/// The "Sign out" row pinned at the bottom of the drawer.
const Key staffDrawerSignOutKey = ValueKey<String>('staff-drawer-sign-out');

/// Key for the drawer item belonging to the destination with [id].
Key staffDrawerItemKey(String id) => ValueKey<String>('drawer-$id');

// One column for everything in the menu. A row's pill is inset [_tileMargin]
// from the drawer's edges and pads its content by [_tilePadding], which puts
// icons and section labels at [_contentInset] and row text at
// `_contentInset + _iconSize + _iconGap`. The header's avatar is centred on the
// icons, so its text lands on the same line as the row text.
const double _tileMargin = Brand.spaceSm;
const double _tilePadding = Brand.spaceMd;
const double _contentInset = _tileMargin + _tilePadding;
const double _iconSize = Brand.spaceLg;
const double _iconGap = Brand.spaceMd;
const double _avatarSize = _iconSize + Brand.spaceMd;
const double _avatarGap = _iconGap - (_avatarSize - _iconSize) / 2;
const double _avatarInset = _contentInset - (_avatarSize - _iconSize) / 2;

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
    // it is not drawn.
    final Map<StaffDestinationGroup, List<StaffDestination>> sections =
        <StaffDestinationGroup, List<StaffDestination>>{
          for (final StaffDestinationGroup group
              in StaffDestinationGroup.values)
            if (destinations.any((StaffDestination d) => d.group == group))
              group: destinations
                  .where((StaffDestination d) => d.group == group)
                  .toList(growable: false),
        };

    void choose(StaffDestination destination) {
      // Close first, then switch: the screen changes behind a drawer that is
      // already sliding away, which is what "auto-closes, then opens that
      // screen" looks like. `closeDrawer` rather than a bare `Navigator.pop`
      // because it is a no-op when the drawer is already closing -- a second
      // tap during the animation must not pop the page underneath.
      Scaffold.maybeOf(context)?.closeDrawer();
      onSelected(destination);
    }

    return Drawer(
      key: staffDrawerKey,
      // The footer takes the bottom inset itself.
      child: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Expanded(
              // Outside the list, so a row scrolled half out of view is cut
              // off short of the footer's divider rather than against it.
              child: Padding(
                padding: const EdgeInsets.only(bottom: Brand.spaceSm),
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: <Widget>[
                    // In the list, so it scrolls away on a short screen and
                    // leaves the room to the destinations. Only Sign out is
                    // pinned.
                    const _DrawerHeader(),
                    for (final MapEntry<
                          StaffDestinationGroup,
                          List<StaffDestination>
                        >
                        section
                        in sections.entries) ...<Widget>[
                      _SectionLabel(section.key.label),
                      for (final StaffDestination destination in section.value)
                        _DrawerTile(
                          key: staffDrawerItemKey(destination.id),
                          icon: staffDestinationIcon(
                            ref,
                            destination,
                            destination == selected
                                ? destination.selectedIcon
                                : destination.icon,
                          ),
                          label: destination.label,
                          selected: destination == selected,
                          onTap: () => choose(destination),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            _SignOutFooter(
              onPressed: () {
                Scaffold.maybeOf(context)?.closeDrawer();
                unawaited(onSignOut());
              },
            ),
          ],
        ),
      ),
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

    // Best-effort: claims identify the staff row by id, so the names need a
    // round trip, and it is chrome rather than content. Both lines are always
    // laid out, blank if need be, so nothing below moves when they arrive.
    final displayRead = ref.watch(staffDisplayProvider);
    final display = displayRead.value;
    final role = ref.watch(staffRoleProvider);
    final String orgName = display?.orgName ?? '';
    final String staffName = (display?.fullName ?? '').trim();
    // The role is a UX convenience for the counter -- it tells someone why a
    // button they expected is missing -- and not an access-control statement;
    // RLS decides what this session can actually do.
    final String who = <String>[
      if (staffName.isNotEmpty) staffName,
      if (role != null) staffRoleLabel(role),
    ].join(' · ');
    // The app's name stands in only once there is no gym name to wait for.
    final String title = orgName.isNotEmpty
        ? orgName
        : (displayRead.isLoading ? ' ' : 'Gym Tross');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            _avatarInset,
            Brand.spaceMd,
            Brand.spaceMd,
            0,
          ),
          child: Row(
            children: <Widget>[
              _Avatar(staffName),
              const SizedBox(width: _avatarGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      who.isEmpty ? ' ' : who,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Draws nothing for a session with one branch, so a single-outlet gym
        // sees no control here. It pads itself by [_switcherPadding], which is
        // taken off here so its icon starts on the icon column.
        const Padding(
          padding: EdgeInsets.only(
            left: _contentInset - _switcherPadding,
            top: Brand.spaceSm,
          ),
          child: BranchSwitcher(),
        ),
        const SizedBox(height: Brand.spaceSm),
        const Divider(
          height: 1,
          indent: _contentInset,
          endIndent: _contentInset,
        ),
      ],
    );
  }
}

/// The signed-in person's initials, or a person glyph while there is no name.
class _Avatar extends StatelessWidget {
  const _Avatar(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<String> words = name
        .split(RegExp(r'\s+'))
        .where((String word) => word.isNotEmpty)
        .toList(growable: false);
    final String initials = <String>[
      if (words.isNotEmpty) words.first.characters.first,
      if (words.length > 1) words.last.characters.first,
    ].join().toUpperCase();

    // Decoration: the name is read from the line beside it.
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: _avatarSize / 2,
        backgroundColor: theme.colorScheme.primaryContainer,
        foregroundColor: theme.colorScheme.onPrimaryContainer,
        child: initials.isEmpty
            ? const Icon(Icons.person)
            // Fixed size, like the circle it has to stay inside.
            : Text(
                initials,
                textScaler: TextScaler.noScaling,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
      ),
    );
  }
}

/// One row of the menu: a destination, or Sign out. It paints its own selected
/// background (see the header).
class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected,
  });

  final Widget icon;
  final String label;
  final VoidCallback onTap;

  /// `null` for a row that is an action and so is never "selected".
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isSelected = selected ?? false;
    final Color foreground = isSelected
        ? theme.colorScheme.onSecondaryContainer
        : theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _tileMargin),
      child: Material(
        type: isSelected ? MaterialType.canvas : MaterialType.transparency,
        color: isSelected ? theme.colorScheme.secondaryContainer : null,
        shape: const StadiumBorder(),
        child: MergeSemantics(
          child: Semantics(
            button: true,
            selected: selected,
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: kMinInteractiveDimension,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _tilePadding,
                    vertical: Brand.spaceXs,
                  ),
                  child: Row(
                    children: <Widget>[
                      IconTheme.merge(
                        data: IconThemeData(size: _iconSize, color: foreground),
                        child: icon,
                      ),
                      const SizedBox(width: _iconGap),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A section heading inside the list, on the icon column.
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
          Brand.spaceXs,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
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
    // The drawer's SafeArea leaves the bottom alone, so the home indicator
    // inset is this footer's to take.
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Divider(
            height: 1,
            indent: _contentInset,
            endIndent: _contentInset,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Brand.spaceSm),
            child: _DrawerTile(
              key: staffDrawerSignOutKey,
              icon: const Icon(Icons.logout),
              label: 'Sign out',
              onTap: onPressed,
            ),
          ),
        ],
      ),
    );
  }
}
