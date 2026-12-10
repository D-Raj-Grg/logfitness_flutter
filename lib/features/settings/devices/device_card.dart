// One reader, and what may be done to it.
//
// Port of a row of the console's `devices-table.tsx`, with its confirmations.
// One addition: turning the SIM modem on asks first, because it replaces the
// key and the door refuses cards until the board is flashed again.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/devices/device.dart';
import 'package:logfitness_flutter/data/devices/devices_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';
import 'package:logfitness_flutter/features/settings/devices/device_dialogs.dart';
import 'package:logfitness_flutter/features/settings/devices/device_providers.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// What a write needs that must still be there after it: none of it belongs to
/// the card, which a re-read of the list may have replaced.
class _Surroundings {
  _Surroundings(BuildContext context)
    : navigator = Navigator.of(context, rootNavigator: true),
      messenger = ScaffoldMessenger.of(context),
      container = ProviderScope.containerOf(context, listen: false);

  final NavigatorState navigator;
  final ScaffoldMessengerState messenger;
  final ProviderContainer container;

  DevicesRepository get repository => container.read(devicesRepositoryProvider);

  void say(String message) {
    if (!messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Re-reads the list whether or not the write is known to have landed.
  Future<T> write<T>(Future<T> Function() call) async {
    try {
      return await call();
    } finally {
      refreshDevices(container);
    }
  }
}

/// What a reader's overflow menu offers.
enum _DeviceAction { openPhone, rename, rotate, status }

/// A name, its status and one line of where and when. Tapping it shows the key
/// prefix and the SIM modem; everything else is in the overflow menu.
class DeviceCard extends ConsumerStatefulWidget {
  const DeviceCard({required this.device, required this.branchName, super.key});

  final Device device;
  final String branchName;

  @override
  ConsumerState<DeviceCard> createState() => _DeviceCardState();
}

class _DeviceCardState extends ConsumerState<DeviceCard> {
  bool _expanded = false;

  Device get device => widget.device;

  Future<void> _rename(BuildContext context) {
    // The reader this dialog names, whatever the card holds at Confirm.
    final Device device = widget.device;
    final _Surroundings around = _Surroundings(context);
    return showDeviceActionDialog<void>(
      context,
      title: 'Rename ${device.name}',
      body:
          'The attendance log shows this name for every check-in at this '
          'reader, past ones included.',
      confirmLabel: 'Save',
      initialName: device.name,
      run: (String name) =>
          around.write(() => around.repository.rename(device.id, name)),
      onDone: (_) => around.say('Renamed.'),
      errorText: (AppFailure f) =>
          deviceErrorMessage(f, 'The reader could not be renamed.'),
    );
  }

  Future<void> _rotate(BuildContext context) {
    // The reader this dialog names, whatever the card holds at Confirm.
    final Device device = widget.device;
    final _Surroundings around = _Surroundings(context);
    return showDeviceActionDialog<String>(
      context,
      title: 'Replace the key for ${device.name}?',
      body:
          'The key it is flashed with (starting ${device.keyPrefix}) stops '
          'working immediately. The reader denies every tap until it is '
          'flashed with the new key.',
      confirmLabel: 'Replace key',
      destructive: true,
      run: (_) => around.write(() => around.repository.rotateKey(device.id)),
      onDone: (String key) => unawaited(
        showDeviceKeyDialog(
          around.navigator,
          title: 'New key for ${device.name}',
          message: 'New key issued. The old one stopped working just now.',
          deviceKey: key,
        ),
      ),
      errorText: (AppFailure f) => deviceReplyLost(f)
          ? 'The reply was lost, so the key may have been replaced. Rotate it '
                'again to get a new one.'
          : deviceErrorMessage(f, 'The key could not be replaced.'),
    );
  }

  Future<void> _setStatus(BuildContext context) {
    // The reader this dialog names, whatever the card holds at Confirm.
    final Device device = widget.device;
    final _Surroundings around = _Surroundings(context);
    final bool disabling = device.isActive;
    return showDeviceActionDialog<void>(
      context,
      title: '${disabling ? 'Disable' : 'Enable'} ${device.name}?',
      body: disabling
          ? 'It refuses every card until it is enabled again. Its key and its '
                'check-in history are kept.'
          : 'It starts letting members in again with the key it already has.',
      confirmLabel: disabling ? 'Disable' : 'Enable',
      destructive: disabling,
      run: (_) => around.write(
        () => around.repository.setStatus(
          device.id,
          disabling ? DeviceStatus.disabled : DeviceStatus.active,
        ),
      ),
      onDone: (_) =>
          around.say(disabling ? 'Reader disabled.' : 'Reader enabled.'),
      errorText: (AppFailure f) =>
          deviceErrorMessage(f, 'The reader could not be changed.'),
    );
  }

  Future<void> _setSmsModem(BuildContext context, bool on) {
    // The reader this dialog names, whatever the card holds at Confirm.
    final Device device = widget.device;
    final _Surroundings around = _Surroundings(context);
    return showDeviceActionDialog<String?>(
      context,
      title: 'Turn ${on ? 'on' : 'off'} SIM modem for ${device.name}?',
      body: on
          ? 'The reader gets a new key and the old one stops working: the door '
                'refuses cards until the board is flashed with the new key.'
          : 'If SMS go through the SIM and this is the only one, messages wait '
                'and are not sent.',
      confirmLabel: on ? 'Turn on' : 'Turn off',
      destructive: true,
      run: (_) =>
          around.write(() => around.repository.setSmsModem(device.id, on: on)),
      onDone: (String? key) {
        if (!on) {
          around.say('${device.name}: SIM modem off.');
          return;
        }
        if (key == null) {
          // No key: the modem was on already, perhaps from a call whose reply
          // was lost, and then the board still holds the old one.
          if (!around.navigator.mounted) return;
          unawaited(
            showDialog<void>(
              context: around.navigator.context,
              builder: (BuildContext context) => AlertDialog(
                title: Text('SIM modem was already on for ${device.name}'),
                content: const Text(
                  'No new key was issued. If the reader refuses cards, rotate '
                  'its key and flash the new one.',
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('OK'),
                  ),
                ],
              ),
            ),
          );
          return;
        }
        around.say(
          '${device.name}: SIM modem on. The reader has a new key: flash it, '
          'then set the SIM up under Settings → Notifications.',
        );
        unawaited(
          showDeviceKeyDialog(
            around.navigator,
            title: 'New key for ${device.name}',
            message:
                'A SIM modem reads every SMS the gym sends, so it got a fresh '
                'key that only you have seen. The old key stopped working: the '
                'reader refuses cards until it is flashed with this one.',
            deviceKey: key,
          ),
        );
      },
      errorText: (AppFailure f) => on && deviceReplyLost(f)
          ? 'The reply was lost, so the SIM modem may be on and the key '
                'replaced. Rotate the key to get a new one.'
          : deviceErrorMessage(
              f,
              'The SIM modem setting could not be changed.',
            ),
    );
  }

  /// Back to the shell and over to the Phone destination, rather than a second
  /// copy of its screen on top of this one.
  void _openPhone(BuildContext context) {
    final ActiveStaffDestination destination = ref.read(
      activeStaffDestinationProvider.notifier,
    );
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    destination.select(kPhoneDestinationId);
  }

  void _onAction(_DeviceAction action) {
    switch (action) {
      case _DeviceAction.openPhone:
        _openPhone(context);
      case _DeviceAction.rename:
        unawaited(_rename(context));
      case _DeviceAction.rotate:
        unawaited(_rotate(context));
      case _DeviceAction.status:
        unawaited(_setStatus(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Set<StaffCapability> caps = ref.watch(staffCapabilitiesProvider);
    final bool ownsSim = caps.contains(StaffCapability.manageSimModem);
    final TextStyle? muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final DateTime? seen = device.lastSeenAt;

    return Card(
      key: ValueKey<String>('device-${device.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Brand.spaceMd,
                Brand.spaceSm,
                Brand.spaceXs,
                Brand.spaceSm,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: Brand.spaceSm,
                          runSpacing: Brand.spaceXs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              device.name,
                              style: theme.textTheme.titleMedium,
                            ),
                            if (device.smsModem)
                              _Pill(
                                'Door + SMS',
                                background: scheme.secondaryContainer,
                                foreground: scheme.onSecondaryContainer,
                              ),
                          ],
                        ),
                        Text(
                          '${widget.branchName} · Last seen '
                          '${seen == null ? 'Never' : formatDateTime(seen)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Brand.spaceSm),
                  _Pill(
                    device.isActive ? 'Active' : 'Disabled',
                    background: device.isActive
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                    foreground: device.isActive
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: scheme.onSurfaceVariant,
                  ),
                  PopupMenuButton<_DeviceAction>(
                    key: ValueKey<String>('device-menu-${device.id}'),
                    tooltip: 'Actions for ${device.name}',
                    onSelected: _onAction,
                    itemBuilder: (_) => <PopupMenuEntry<_DeviceAction>>[
                      if (device.smsModem &&
                          caps.contains(StaffCapability.usePhone))
                        const PopupMenuItem<_DeviceAction>(
                          value: _DeviceAction.openPhone,
                          child: Text('Open phone'),
                        ),
                      const PopupMenuItem<_DeviceAction>(
                        value: _DeviceAction.rename,
                        child: Text('Rename'),
                      ),
                      // A SIM modem's key reads every SMS, so only the owner
                      // may mint one.
                      if (!device.smsModem || ownsSim)
                        const PopupMenuItem<_DeviceAction>(
                          value: _DeviceAction.rotate,
                          child: Text('Rotate key'),
                        ),
                      PopupMenuItem<_DeviceAction>(
                        value: _DeviceAction.status,
                        child: Text(device.isActive ? 'Disable' : 'Enable'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Brand.spaceMd,
                0,
                Brand.spaceMd,
                Brand.spaceSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text('Key ${device.keyPrefix}…', style: muted),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: <Widget>[
                        Expanded(child: Text('SIM modem', style: muted)),
                        if (ownsSim)
                          Semantics(
                            label: 'SIM modem for ${device.name}',
                            child: Switch(
                              key: ValueKey<String>('device-sim-${device.id}'),
                              value: device.smsModem,
                              onChanged: (bool on) =>
                                  unawaited(_setSmsModem(context, on)),
                            ),
                          )
                        else
                          Text(device.smsModem ? 'On' : 'Off', style: muted),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {required this.background, required this.foreground});

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Brand.spaceSm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(Brand.radiusSmall),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: foreground),
      ),
    );
  }
}
