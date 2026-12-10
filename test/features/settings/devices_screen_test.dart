// Settings -> Devices: who is offered what, the confirmations, and the one
// showing of a key.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/devices/device.dart';
import 'package:logfitness_flutter/data/devices/devices_repository.dart';
import 'package:logfitness_flutter/data/staff/permission_key.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/settings/devices/device_dialogs.dart';
import 'package:logfitness_flutter/features/settings/devices/device_providers.dart';
import 'package:logfitness_flutter/features/settings/devices/devices_screen.dart';
import 'package:logfitness_flutter/features/settings/devices/register_device_sheet.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

Device _device(String id, {bool sim = false, bool active = true}) => Device(
  id: id,
  branchId: 'b1',
  name: 'Door $id',
  keyPrefix: 'lgd_$id',
  status: active ? DeviceStatus.active : DeviceStatus.disabled,
  createdAt: DateTime.utc(2026, 12),
  smsModem: sim,
);

Branch _branch(String id, String name, {bool active = true}) => Branch(
  id: id,
  orgId: 'o1',
  name: name,
  status: active ? BranchStatus.active : BranchStatus.inactive,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

class _FakeDevices implements DevicesRepository {
  _FakeDevices(this.rows);

  List<Device> rows;
  final List<String> calls = <String>[];
  Object? listError;
  Object? writeError;
  Completer<void>? gate;
  bool simAlreadyOn = false;

  Future<void> _write(String call) async {
    calls.add(call);
    await gate?.future;
    if (writeError != null) throw writeError!;
  }

  @override
  Future<List<Device>> listDevices({Set<String>? branchIds}) async {
    if (listError != null) throw listError!;
    return rows;
  }

  @override
  Future<({String name, String key})> registerDevice({
    required String branchId,
    required String name,
  }) async {
    await _write('register $branchId $name');
    return (name: name, key: 'lgd_registered');
  }

  @override
  Future<String> rotateKey(String deviceId) async {
    await _write('rotate $deviceId');
    return 'lgd_rotated';
  }

  @override
  Future<void> rename(String deviceId, String name) =>
      _write('rename $deviceId $name');

  @override
  Future<void> setStatus(String deviceId, DeviceStatus status) =>
      _write('status $deviceId ${status.name}');

  @override
  Future<String?> setSmsModem(String deviceId, {required bool on}) async {
    await _write('sim $deviceId $on');
    return on && !simAlreadyOn ? 'lgd_sim' : null;
  }
}

class _FakeDestination extends ActiveStaffDestination {
  @override
  String build() => 'settings';

  @override
  void select(String id) => state = id;
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  _FakeDevices repository, {
  StaffRole role = StaffRole.owner,
}) async {
  final container = ProviderContainer(
    retry: (int count, Object error) => null,
    overrides: [
      devicesRepositoryProvider.overrideWithValue(repository),
      staffCapabilitiesProvider.overrideWithValue(capabilitiesFor(role)),
      writableBranchIdsProvider.overrideWithValue(
        role == StaffRole.owner ? null : <String>{'b1'},
      ),
      branchesProvider.overrideWith(
        (Ref ref) async => <Branch>[
          _branch('b0', 'Closed', active: false),
          _branch('b1', 'Main'),
          _branch('b2', 'Other'),
        ],
      ),
      activeStaffDestinationProvider.overrideWith(_FakeDestination.new),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DevicesScreen()),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return container;
}

Future<void> _menu(WidgetTester tester, String id, String item) async {
  await tester.tap(find.byKey(ValueKey<String>('device-menu-$id')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.byKey(deviceConfirmKey));
  await tester.pumpAndSettle();
}

void main() {
  group('capabilities', () {
    test('readers are the owner and manager; the SIM is the owner', () {
      for (final role in StaffRole.values) {
        final caps = capabilitiesFor(role);
        expect(
          caps.contains(StaffCapability.manageDevices),
          role == StaffRole.owner || role == StaffRole.manager,
          reason: role.wire,
        );
        expect(
          caps.contains(StaffCapability.manageSimModem),
          role == StaffRole.owner,
          reason: role.wire,
        );
      }
    });

    test('without settings.devices neither is offered', () {
      final caps = capabilitiesWithPermissions(
        StaffRole.owner,
        PermissionKey.values.toSet()..remove(PermissionKey.settingsDevices),
      );
      expect(caps, isNot(contains(StaffCapability.manageDevices)));
      expect(caps, isNot(contains(StaffCapability.manageSimModem)));
    });
  });

  testWidgets('a front desk is refused', (tester) async {
    await _pump(
      tester,
      _FakeDevices(<Device>[_device('1')]),
      role: StaffRole.frontDesk,
    );
    expect(find.text('Door 1'), findsNothing);
    expect(find.byKey(registerDeviceButtonKey), findsNothing);
  });

  testWidgets('a card is compact; the key and note are one tap away', (
    tester,
  ) async {
    await _pump(tester, _FakeDevices(<Device>[_device('1')]));

    expect(find.text('Main · Last seen Never'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.textContaining('lgd_1'), findsNothing);
    expect(find.textContaining('signs in with its own key'), findsNothing);

    await tester.tap(find.text('Door 1'));
    await tester.pumpAndSettle();
    expect(find.text('Key lgd_1…'), findsOneWidget);

    await tester.tap(find.byKey(devicesInfoButtonKey));
    await tester.pumpAndSettle();
    expect(find.textContaining('signs in with its own key'), findsOneWidget);
  });

  testWidgets('a manager sees On, and cannot rotate a SIM reader', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeDevices(<Device>[_device('1', sim: true)]),
      role: StaffRole.manager,
    );

    await tester.tap(find.text('Door 1'));
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNothing);
    expect(find.text('On'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('device-menu-1')));
    await tester.pumpAndSettle();
    expect(find.text('Rotate key'), findsNothing);
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Open phone'), findsOneWidget);
  });

  testWidgets('Open phone goes back to the shell and selects Phone', (
    tester,
  ) async {
    final container = await _pump(
      tester,
      _FakeDevices(<Device>[_device('1', sim: true)]),
    );

    await _menu(tester, '1', 'Open phone');

    expect(find.byType(DevicesScreen), findsNothing);
    expect(container.read(activeStaffDestinationProvider), 'phone');
  });

  testWidgets('rotate confirms, then shows the key until it is acknowledged', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    final repository = _FakeDevices(<Device>[_device('1')]);
    await _pump(tester, repository);

    await _menu(tester, '1', 'Rotate key');
    expect(find.text('Replace the key for Door 1?'), findsOneWidget);
    expect(find.textContaining('(starting lgd_1)'), findsOneWidget);
    expect(repository.calls, isEmpty);

    // The re-read fails: the key is shown all the same.
    repository.listError = const AppFailure(FailureKind.offline, 'offline');
    await _confirm(tester);

    expect(find.text('New key for Door 1'), findsOneWidget);
    expect(find.text('lgd_rotated'), findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('lgd_rotated'), findsOneWidget);

    await tester.tap(find.text('Copy key'));
    await tester.pumpAndSettle();
    expect(copied, 'lgd_rotated');
    expect(find.text('Copied'), findsOneWidget);

    await tester.tap(find.byKey(deviceKeyDoneKey));
    await tester.pumpAndSettle();
    expect(find.text('lgd_rotated'), findsNothing);
  });

  testWidgets('a call in flight holds the dialog and cannot be repeated', (
    tester,
  ) async {
    final repository = _FakeDevices(<Device>[_device('1')])
      ..gate = Completer<void>();
    await _pump(tester, repository);

    await _menu(tester, '1', 'Disable');
    await tester.tap(find.byKey(deviceConfirmKey));
    await tester.pump();
    await tester.tap(find.byKey(deviceConfirmKey));
    await tester.tapAt(const Offset(5, 5));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Disable Door 1?'), findsOneWidget);
    expect(repository.calls, <String>['status 1 disabled']);

    repository.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Disable Door 1?'), findsNothing);
    expect(find.text('Reader disabled.'), findsOneWidget);
  });

  testWidgets('a lost rotate reply says the key may have changed', (
    tester,
  ) async {
    final repository = _FakeDevices(<Device>[_device('1')])
      ..writeError = const AppFailure(FailureKind.offline, 'offline');
    await _pump(tester, repository);

    await _menu(tester, '1', 'Rotate key');
    await _confirm(tester);

    expect(
      find.textContaining('the key may have been replaced'),
      findsOneWidget,
    );
  });

  testWidgets('enable and rename', (tester) async {
    final repository = _FakeDevices(<Device>[_device('1', active: false)]);
    await _pump(tester, repository);

    await _menu(tester, '1', 'Enable');
    expect(
      find.text(
        'It starts letting members in again with the key it already has.',
      ),
      findsOneWidget,
    );
    await _confirm(tester);
    expect(find.text('Reader enabled.'), findsOneWidget);

    await _menu(tester, '1', 'Rename');
    await tester.enterText(find.byKey(deviceNameFieldKey), '   ');
    await _confirm(tester);
    expect(find.text('Name the reader, e.g. "Front door"'), findsOneWidget);
    await tester.enterText(find.byKey(deviceNameFieldKey), ' Back ');
    await _confirm(tester);

    expect(repository.calls, <String>['status 1 active', 'rename 1 Back']);
  });

  testWidgets('turning the SIM on asks first, then shows the new key', (
    tester,
  ) async {
    final repository = _FakeDevices(<Device>[_device('1')]);
    await _pump(tester, repository);
    await tester.tap(find.text('Door 1'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('device-sim-1')));
    await tester.pumpAndSettle();
    expect(find.text('Turn on SIM modem for Door 1?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);

    await tester.tap(find.byKey(const ValueKey<String>('device-sim-1')));
    await tester.pumpAndSettle();
    await _confirm(tester);

    expect(repository.calls, <String>['sim 1 true']);
    expect(find.text('lgd_sim'), findsOneWidget);
    expect(find.textContaining('SIM modem reads every SMS'), findsOneWidget);
  });

  testWidgets('a re-ordered list does not move an open dialog to another '
      'reader', (tester) async {
    final repository = _FakeDevices(<Device>[_device('1'), _device('2')]);
    final container = await _pump(tester, repository);

    await _menu(tester, '1', 'Disable');
    repository.rows = <Device>[_device('2'), _device('1')];
    container.invalidate(devicesProvider);
    await tester.pumpAndSettle();
    await _confirm(tester);

    expect(repository.calls, <String>['status 1 disabled']);
  });

  testWidgets('a SIM already on says the key may be stale', (tester) async {
    final repository = _FakeDevices(<Device>[_device('1')])
      ..simAlreadyOn = true;
    await _pump(tester, repository);
    await tester.tap(find.text('Door 1'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('device-sim-1')));
    await tester.pumpAndSettle();
    await _confirm(tester);

    expect(find.textContaining('rotate its key'), findsOneWidget);
  });

  testWidgets('turning the SIM off asks first', (tester) async {
    final repository = _FakeDevices(<Device>[_device('1', sim: true)]);
    await _pump(tester, repository);
    await tester.tap(find.text('Door 1'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('device-sim-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('messages wait'), findsOneWidget);
    await _confirm(tester);

    expect(find.text('Door 1: SIM modem off.'), findsOneWidget);
  });

  testWidgets('registering: active branches, first preselected, key shown', (
    tester,
  ) async {
    final repository = _FakeDevices(<Device>[]);
    await _pump(tester, repository, role: StaffRole.manager);
    expect(find.textContaining('No readers yet.'), findsOneWidget);

    await tester.tap(find.byKey(registerDeviceButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Main'), findsOneWidget);

    await tester.tap(find.byKey(registerDeviceSubmitKey));
    await tester.pumpAndSettle();
    expect(find.text('Name the reader, e.g. "Front door"'), findsOneWidget);

    repository.gate = Completer<void>();
    await tester.enterText(find.byKey(registerDeviceNameKey), 'Gate');
    await tester.tap(find.byKey(registerDeviceSubmitKey));
    await tester.pump();
    expect(find.text('Registering...'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Registering...'), findsOneWidget);

    repository.gate!.complete();
    await tester.pumpAndSettle();

    expect(repository.calls, <String>['register b1 Gate']);
    expect(find.text('Gate registered.'), findsOneWidget);
    expect(find.text('lgd_registered'), findsOneWidget);
  });
}
