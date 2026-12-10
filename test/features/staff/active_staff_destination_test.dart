// The signal polling screens gate their timers on: which staff destination is
// on screen. The shell's two writers (the bottom bar and the side menu) are
// covered against the real shell in `staff_shell_test.dart`; this is the state
// itself and the helper a screen reads it through.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every `overrides`
// list below stays an untyped literal.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// A role the test can change mid-run, standing in for a session that signs
/// out and another that signs in.
class _Role extends Notifier<StaffRole?> {
  @override
  StaffRole? build() => StaffRole.owner;

  void set(StaffRole? role) => state = role;
}

final _role = NotifierProvider<_Role, StaffRole?>(_Role.new);

class _Capabilities extends Notifier<Set<StaffCapability>> {
  @override
  Set<StaffCapability> build() => <StaffCapability>{
    StaffCapability.lookUpMember,
    StaffCapability.walkInSignup,
  };

  void set(Set<StaffCapability> next) => state = next;
}

final _capabilities = NotifierProvider<_Capabilities, Set<StaffCapability>>(
  _Capabilities.new,
);

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [staffRoleProvider.overrideWith((ref) => ref.watch(_role))],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('state', () {
    test('starts on the first destination the role is offered', () {
      final container = _container();

      expect(container.read(activeStaffDestinationProvider), 'dashboard');

      container.read(_role.notifier).set(StaffRole.trainer);
      expect(container.read(activeStaffDestinationProvider), 'dashboard');
    });

    test('is empty when there is no staff role', () {
      final container = _container();
      container.read(_role.notifier).set(null);

      expect(container.read(activeStaffDestinationProvider), '');
    });

    test('select makes the destination active', () {
      final container = _container();

      container
          .read(activeStaffDestinationProvider.notifier)
          .select('visitors');

      expect(container.read(activeStaffDestinationProvider), 'visitors');
    });

    test('select ignores a destination the role is not offered', () {
      final container = _container();
      container.read(_role.notifier).set(StaffRole.trainer);

      final active = container.read(activeStaffDestinationProvider.notifier);
      active.select('collection'); // the cash drawer: not a trainer's
      active.select('no-such-destination');

      expect(container.read(activeStaffDestinationProvider), 'dashboard');
    });

    test('a change of permissions keeps the screen while still offered', () {
      final container = ProviderContainer(
        overrides: [
          staffRoleProvider.overrideWith((ref) => ref.watch(_role)),
          staffCapabilitiesProvider.overrideWith(
            (ref) => ref.watch(_capabilities),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(activeStaffDestinationProvider, (_, _) {});
      container
          .read(activeStaffDestinationProvider.notifier)
          .select('visitors');

      container.read(_capabilities.notifier).set(<StaffCapability>{
        StaffCapability.lookUpMember,
        StaffCapability.walkInSignup,
        StaffCapability.checkIn,
      });
      expect(container.read(activeStaffDestinationProvider), 'visitors');

      // No longer offered: back to the first that is.
      container.read(_capabilities.notifier).set(<StaffCapability>{
        StaffCapability.lookUpMember,
      });
      expect(container.read(activeStaffDestinationProvider), 'dashboard');
    });

    test('starts over when the role changes', () {
      final container = _container();
      container.listen(activeStaffDestinationProvider, (_, _) {});
      container
          .read(activeStaffDestinationProvider.notifier)
          .select('settings');
      expect(container.read(activeStaffDestinationProvider), 'settings');

      // Signed out, then someone with another role signs in.
      container.read(_role.notifier).set(null);
      expect(container.read(activeStaffDestinationProvider), '');
      container.read(_role.notifier).set(StaffRole.frontDesk);

      expect(container.read(activeStaffDestinationProvider), 'dashboard');
    });
  });

  group('isStaffDestinationActive', () {
    testWidgets('is true only for the destination on screen', (tester) async {
      final container = _container();
      final seen = <String, bool>{};

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              seen['dashboard'] = isStaffDestinationActive(ref, 'dashboard');
              seen['visitors'] = isStaffDestinationActive(ref, 'visitors');
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(seen, <String, bool>{'dashboard': true, 'visitors': false});

      container
          .read(activeStaffDestinationProvider.notifier)
          .select('visitors');
      await tester.pump();
      expect(seen, <String, bool>{'dashboard': false, 'visitors': true});
    });

    testWidgets('rebuilds only when that destination gains or loses focus', (
      tester,
    ) async {
      final container = _container();
      var builds = 0;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              builds++;
              isStaffDestinationActive(ref, 'visitors');
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(builds, 1);

      final active = container.read(activeStaffDestinationProvider.notifier);

      // Moving between two other tabs is not this screen's business.
      active.select('collection');
      await tester.pump();
      expect(builds, 1);

      active.select('visitors');
      await tester.pump();
      expect(builds, 2);

      active.select('members');
      await tester.pump();
      expect(builds, 3);
    });
  });
}
