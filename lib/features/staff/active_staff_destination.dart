// Which staff destination is on screen, as state any screen can read.
//
// WHY THIS EXISTS
//
// The shell keeps every visited destination mounted in an `IndexedStack`, so a
// screen has no way to tell from its own build whether it is the one the user
// is looking at. A screen that polls (the request lists refresh every 45 s
// while visible -- global-constraints "Polling, not realtime") would otherwise
// keep polling from a hidden tab, which is network and battery spent on
// something nobody can see. This is the signal those timers gate on.
//
// The shell is also the one writer: the bottom bar and the side menu both end
// in [ActiveStaffDestination.select], and the shell derives which child of the
// stack to show from this state rather than keeping a second copy, so what a
// screen reads here and what is on screen cannot drift apart.
//
// IMPORT CYCLE, KNOWINGLY
//
// This file imports `staff_destinations.dart` (to know the first destination
// a role is offered), which imports every destination's screen -- and a polling
// screen will import this file. Dart allows that, and nothing here is
// evaluated at import time, so it is harmless; splitting `staffDestinations`
// from the screens it builds would remove it and is a bigger change than this
// signal is worth.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_destinations.dart';

/// The id (`StaffDestination.id`) of the destination on screen.
///
/// Starts on the first destination the signed-in role is offered -- what the
/// shell opens on. A change of role or permissions keeps the current one while
/// it is still offered; otherwise it goes back to the first. Signing out
/// leaves `''` (nothing on screen), and a different person signing in gets a
/// new provider scope altogether (`account_scope.dart`), so neither inherits
/// the last screen.
class ActiveStaffDestination extends Notifier<String> {
  /// The last id this notifier showed. A field, because `stateOrNull` is null
  /// during a rebuild while the notifier itself is kept.
  String _current = '';

  @override
  String build() {
    final List<StaffDestination> offered = _offered(
      ref.watch(staffRoleProvider),
      ref.watch(staffCapabilitiesProvider),
      ref.watch(staffDestinationsProvider),
    );
    if (offered.any((StaffDestination d) => d.id == _current)) {
      return _current;
    }
    return _current = offered.isEmpty ? '' : offered.first.id;
  }

  /// Makes [id] the destination on screen.
  ///
  /// An id this role is not offered is ignored, so the state never names a
  /// screen the shell would not show (the shell falls back to the first
  /// destination for an id it cannot find, and the two must agree).
  void select(String id) {
    final List<StaffDestination> offered = _offered(
      ref.read(staffRoleProvider),
      ref.read(staffCapabilitiesProvider),
      ref.read(staffDestinationsProvider),
    );
    if (offered.any((StaffDestination d) => d.id == id)) {
      state = _current = id;
    }
  }
}

/// What the signed-in role is offered; nothing without a staff role.
///
/// Fails closed on the role, as the shell does, not on the destination list:
/// Settings requires no capability, so an unresolved session would otherwise
/// be "on" Settings.
List<StaffDestination> _offered(
  StaffRole? role,
  Set<StaffCapability> capabilities,
  List<StaffDestination> all,
) => role == null
    ? const <StaffDestination>[]
    : destinationsFor(capabilities, from: all);

final activeStaffDestinationProvider =
    NotifierProvider<ActiveStaffDestination, String>(
      ActiveStaffDestination.new,
    );

/// Whether the destination with [id] is the one on screen.
///
/// For a widget's `build`: it watches, and only rebuilds when [id] becomes or
/// stops being the active one, not on every change of tab. A timer callback
/// cannot `watch`; there, ask the provider directly --
/// `ref.read(activeStaffDestinationProvider) == id` -- at each tick.
bool isStaffDestinationActive(WidgetRef ref, String id) => ref.watch(
  activeStaffDestinationProvider.select((String active) => active == id),
);
