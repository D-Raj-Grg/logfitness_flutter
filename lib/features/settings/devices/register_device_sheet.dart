// "Register a reader": a name and a branch, then the new key, once.
//
// Port of the console's `register-device-form.tsx`.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/branches/branch.dart';
import 'package:logfitness_flutter/data/branches/branches_repository.dart';
import 'package:logfitness_flutter/data/devices/device.dart';
import 'package:logfitness_flutter/data/devices/devices_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/picker_field.dart';
import 'package:logfitness_flutter/features/settings/devices/device_dialogs.dart';
import 'package:logfitness_flutter/features/settings/devices/device_providers.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

const Key registerDeviceNameKey = ValueKey<String>('register-device-name');
const Key registerDeviceSubmitKey = ValueKey<String>('register-device-submit');

Future<void> showRegisterDeviceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Not draggable: a drag ends in `Navigator.pop`, which `PopScope` does not
    // see, so a swipe mid-save would lose the result.
    showDragHandle: false,
    enableDrag: false,
    builder: (_) => const _RegisterDeviceSheet(),
  );
}

class _RegisterDeviceSheet extends ConsumerStatefulWidget {
  const _RegisterDeviceSheet();

  @override
  ConsumerState<_RegisterDeviceSheet> createState() =>
      _RegisterDeviceSheetState();
}

class _RegisterDeviceSheetState extends ConsumerState<_RegisterDeviceSheet> {
  final TextEditingController _name = TextEditingController();
  String? _branchId;
  bool _busy = false;
  String? _nameError;
  String? _branchError;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit(String? branchId) async {
    if (_busy) return;
    final String? nameError = deviceNameError(_name.text);
    final String? branchError = branchId == null ? 'Pick a branch' : null;
    setState(() {
      _nameError = nameError;
      _branchError = branchError;
      _error = null;
    });
    if (nameError != null || branchId == null) return;

    // All taken before the call: the key must reach the screen even if this
    // sheet does not survive it.
    final NavigatorState navigator = Navigator.of(context);
    final ModalRoute<Object?> route = ModalRoute.of(context)!;
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final DevicesRepository repository = ref.read(devicesRepositoryProvider);
    setState(() => _busy = true);

    final ({String name, String key}) registered;
    try {
      registered = await repository.registerDevice(
        branchId: branchId,
        name: _name.text,
      );
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      refreshDevices(container);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = deviceReplyLost(failure)
            ? 'The reply was lost, so the reader may have been registered. '
                  'If it is in the list, rotate its key to get one.'
            : deviceErrorMessage(
                failure,
                'The reader could not be registered.',
              );
      });
      return;
    }
    closeDeviceRoute(navigator, route);
    refreshDevices(container);
    unawaited(
      showDeviceKeyDialog(
        navigator,
        title: '${registered.name} registered.',
        message: 'This is the key for ${registered.name}.',
        deviceKey: registered.key,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Set<String>? mine = ref.watch(writableBranchIdsProvider);
    final AsyncValue<List<Branch>> branches = ref.watch(branchesProvider);
    final List<Branch> options = <Branch>[
      for (final Branch branch in branches.value ?? const <Branch>[])
        if (branch.isActive && (mine == null || mine.contains(branch.id)))
          branch,
    ];
    final String? branchId = options.any((Branch b) => b.id == _branchId)
        ? _branchId
        : options.firstOrNull?.id;

    return PopScope(
      canPop: !_busy,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Brand.spaceMd,
            Brand.spaceLg,
            Brand.spaceMd,
            Brand.spaceMd,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('Register a reader', style: theme.textTheme.titleLarge),
              const SizedBox(height: Brand.spaceXs),
              Text(
                'A reader belongs to one branch. Members tapping a card on it '
                'are checked in there.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Brand.spaceMd),
              TextField(
                key: registerDeviceNameKey,
                controller: _name,
                enabled: !_busy,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Name',
                  hintText: 'Front door',
                  errorText: _nameError,
                  errorMaxLines: 2,
                ),
              ),
              const SizedBox(height: Brand.spaceMd),
              PickerField<String>(
                // A new field once the branches arrive: a `FormField` keeps
                // its first value.
                key: ValueKey<String>('register-device-branch-$branchId'),
                label: 'Branch',
                enabled: !_busy,
                value: branchId,
                helperText: branches.hasError && options.isEmpty
                    ? 'The branches could not be loaded.'
                    : null,
                options: <PickerOption<String>>[
                  for (final Branch branch in options)
                    PickerOption<String>(value: branch.id, label: branch.name),
                ],
                onChanged: (String? next) => setState(() => _branchId = next),
              ),
              if (_branchError != null)
                Text(
                  _branchError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: Brand.spaceMd),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ],
              const SizedBox(height: Brand.spaceMd),
              FilledButton(
                key: registerDeviceSubmitKey,
                onPressed: _busy || options.isEmpty
                    ? null
                    : () => unawaited(_submit(branchId)),
                child: Text(_busy ? 'Registering...' : 'Register reader'),
              ),
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
