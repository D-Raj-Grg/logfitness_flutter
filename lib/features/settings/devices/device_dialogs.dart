// The two dialogs of Settings -> Devices: a confirmation that stays up while
// its call runs, and the one showing of a reader's key.
//
// THE KEY lives in the key dialog's widget and nowhere else: never a provider,
// a log, an error report or a cache. Closing the dialog loses it, and only
// rotating gets another.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/devices/device.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';

const Key deviceConfirmKey = ValueKey<String>('device-confirm');
const Key deviceNameFieldKey = ValueKey<String>('device-name-field');
const Key deviceKeyTextKey = ValueKey<String>('device-key-text');
const Key deviceKeyDoneKey = ValueKey<String>('device-key-done');

/// Closes [route] and no other, whatever has been pushed since.
void closeDeviceRoute(NavigatorState navigator, ModalRoute<Object?> route) {
  if (!navigator.mounted || !route.isActive) return;
  if (route.isCurrent) {
    navigator.pop();
  } else {
    navigator.removeRoute(route);
  }
}

/// Asks, then runs [run] with the dialog held open: neither the barrier nor
/// Back closes it while the call is in flight, and a failure is shown in it.
/// [onDone] runs after it has closed, and runs even if it was torn down first,
/// so a key that came back is never dropped.
///
/// With [initialName] it also asks for a name, passed to [run] trimmed.
Future<void> showDeviceActionDialog<T>(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  required Future<T> Function(String name) run,
  required void Function(T result) onDone,
  required String Function(AppFailure failure) errorText,
  String? initialName,
  bool destructive = false,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _DeviceActionDialog<T>(
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      run: run,
      onDone: onDone,
      errorText: errorText,
      initialName: initialName,
      destructive: destructive,
    ),
  );
}

class _DeviceActionDialog<T> extends StatefulWidget {
  const _DeviceActionDialog({
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.run,
    required this.onDone,
    required this.errorText,
    required this.initialName,
    required this.destructive,
  });

  final String title;
  final String body;
  final String confirmLabel;
  final Future<T> Function(String name) run;
  final void Function(T result) onDone;
  final String Function(AppFailure failure) errorText;
  final String? initialName;
  final bool destructive;

  @override
  State<_DeviceActionDialog<T>> createState() => _DeviceActionDialogState<T>();
}

class _DeviceActionDialogState<T> extends State<_DeviceActionDialog<T>> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName ?? '',
  );
  bool _busy = false;
  String? _nameError;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final bool asksName = widget.initialName != null;
    final String? invalid = asksName ? deviceNameError(_name.text) : null;
    if (invalid != null) {
      setState(() => _nameError = invalid);
      return;
    }
    final NavigatorState navigator = Navigator.of(context);
    final ModalRoute<Object?> route = ModalRoute.of(context)!;
    setState(() {
      _busy = true;
      _nameError = null;
      _error = null;
    });

    final T result;
    try {
      result = await widget.run(_name.text.trim());
    } catch (error, stackTrace) {
      final String message = widget.errorText(mapError(error, stackTrace));
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = message;
      });
      return;
    }
    closeDeviceRoute(navigator, route);
    widget.onDone(result);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(widget.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(widget.body),
              if (widget.initialName != null) ...<Widget>[
                const SizedBox(height: Brand.spaceMd),
                TextField(
                  key: deviceNameFieldKey,
                  controller: _name,
                  enabled: !_busy,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => unawaited(_submit()),
                  decoration: InputDecoration(
                    labelText: 'Name',
                    errorText: _nameError,
                    errorMaxLines: 2,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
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
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: deviceConfirmKey,
            onPressed: _busy ? null : () => unawaited(_submit()),
            style: widget.destructive
                ? FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  )
                : null,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.confirmLabel),
          ),
        ],
      ),
    );
  }
}

/// Shows a reader's new key over [navigator], which outlives whatever sheet or
/// card asked for it. Only "I have copied it" closes it.
Future<void> showDeviceKeyDialog(
  NavigatorState navigator, {
  required String title,
  required String message,
  required String deviceKey,
}) async {
  if (!navigator.mounted) return;
  await showDialog<void>(
    context: navigator.context,
    barrierDismissible: false,
    builder: (_) =>
        _DeviceKeyDialog(title: title, message: message, deviceKey: deviceKey),
  );
}

class _DeviceKeyDialog extends StatefulWidget {
  const _DeviceKeyDialog({
    required this.title,
    required this.message,
    required this.deviceKey,
  });

  final String title;
  final String message;
  final String deviceKey;

  @override
  State<_DeviceKeyDialog> createState() => _DeviceKeyDialogState();
}

class _DeviceKeyDialogState extends State<_DeviceKeyDialog> {
  bool _copied = false;

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.deviceKey));
    } catch (_) {
      // The key is still selectable on screen, and the error is not passed on:
      // it could carry what was being copied.
      return;
    }
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(widget.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(widget.message),
              const SizedBox(height: Brand.spaceMd),
              Text(
                'Copy this key now. It is shown once and cannot be read back '
                'later.',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: Brand.spaceSm),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(Brand.spaceSm + Brand.spaceXs),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(Brand.radiusSmall),
                ),
                child: SelectableText(
                  widget.deviceKey,
                  key: deviceKeyTextKey,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontFamily: 'monospace',
                    fontFamilyFallback: const <String>['Menlo', 'Courier'],
                  ),
                ),
              ),
              const SizedBox(height: Brand.spaceSm),
              OutlinedButton.icon(
                onPressed: () => unawaited(_copy()),
                icon: Icon(_copied ? Icons.check : Icons.copy),
                label: Text(_copied ? 'Copied' : 'Copy key'),
              ),
              const SizedBox(height: Brand.spaceSm),
              Text(
                "Paste it into the reader's config.h and flash it. Lost it? "
                'Rotate the key from the list of readers and flash the new '
                'one.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          FilledButton(
            key: deviceKeyDoneKey,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('I have copied it'),
          ),
        ],
      ),
    );
  }
}
