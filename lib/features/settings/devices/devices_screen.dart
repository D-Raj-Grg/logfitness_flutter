// Settings -> Devices (owner and manager): the RFID readers at the door.
//
// Port of the console's `/settings/devices`. A manager sees and changes only
// the readers at their own branches; the SIM modem is the owner's.
//
// One scroll rather than `AsyncListView`: the introduction and the Register
// button stay above the readers' loading, empty and failed states.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/devices/device.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/common/list_kit.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/settings/devices/device_card.dart';
import 'package:logfitness_flutter/features/settings/devices/device_providers.dart';
import 'package:logfitness_flutter/features/settings/devices/register_device_sheet.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

const Key registerDeviceButtonKey = ValueKey<String>('devices-register');
const Key devicesInfoButtonKey = ValueKey<String>('devices-info');

class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool allowed = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.manageDevices);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Devices'),
        actions: <Widget>[
          if (allowed)
            IconButton(
              key: devicesInfoButtonKey,
              tooltip: 'About reader keys',
              icon: const Icon(Icons.info_outline),
              onPressed: () => unawaited(_showKeyNote(context)),
            ),
        ],
      ),
      body: allowed
          ? const _DevicesBody()
          : const FailureView(
              failure: AppFailure(
                FailureKind.refused,
                'Only an owner or manager can manage readers.',
              ),
            ),
    );
  }
}

Future<void> _showKeyNote(BuildContext context) => showDialog<void>(
  context: context,
  builder: (BuildContext dialogContext) => AlertDialog(
    title: const Text('About reader keys'),
    content: const SingleChildScrollView(
      child: Text(
        'A reader signs in with its own key, not a staff account. The key is '
        'shown once, when it is created; only a fingerprint of it is stored. '
        'A card tapped on a reader that belongs to nobody yet waits on the '
        'member profile, under Access card, to be assigned.',
      ),
    ),
    actions: <Widget>[
      TextButton(
        onPressed: () => Navigator.of(dialogContext).pop(),
        child: const Text('Close'),
      ),
    ],
  ),
);

class _DevicesBody extends ConsumerWidget {
  const _DevicesBody();

  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(branchesProvider)
      ..invalidate(devicesProvider);
    try {
      await ref.read(devicesProvider.future);
    } catch (_) {
      // The list itself says what failed; this only ends the pull.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final AsyncValue<List<Device>> devices = ref.watch(devicesProvider);
    final Map<String, String> branchNames = ref.watch(branchNamesProvider);
    final List<Device>? rows = devices.value;
    final bool failed =
        devices.hasError && (!devices.isLoading || devices.retrying);

    return RefetchLine(
      active: devices.isLoading && rows != null,
      child: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            Brand.spaceMd,
            Brand.spaceMd,
            kListBottomPadding,
          ),
          children: <Widget>[
            Text(
              'RFID readers at the door. A member taps their card and is '
              'checked in if their membership is active and nothing is owed.',
              style: muted,
            ),
            const SizedBox(height: Brand.spaceMd),
            FilledButton.icon(
              key: registerDeviceButtonKey,
              onPressed: () => unawaited(showRegisterDeviceSheet(context)),
              icon: const Icon(Icons.add),
              label: const Text('Register a reader'),
            ),
            const SizedBox(height: Brand.spaceMd),
            if (failed)
              FailureView(
                failure: mapError(devices.error!, devices.stackTrace),
                onRetry: () => ref.invalidate(devicesProvider),
              ),
            if (rows == null && !failed)
              const SkeletonRows(count: 3, horizontalPadding: 0)
            else if (rows != null && rows.isEmpty && !failed)
              const EmptyView(
                icon: Icons.contactless_outlined,
                message:
                    'No readers yet. Register one above, then flash its key '
                    'onto the reader.',
              )
            else if (rows != null)
              for (final Device device in rows)
                Padding(
                  key: ValueKey<String>(device.id),
                  padding: const EdgeInsets.only(bottom: Brand.spaceSm),
                  child: DeviceCard(
                    device: device,
                    branchName: branchNames[device.branchId] ?? '--',
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
