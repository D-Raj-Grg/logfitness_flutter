// The "Update available" dialog, and when it may appear: over the shell itself
// and nothing else. A payment or any other form is a pushed screen, a sheet or
// a dialog, which makes the shell's route not the current one; a form that
// lives in the shell has the keyboard. Either way it waits for another time.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/app_update/update_controller.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';

/// Opens the App Store page, saying so if nothing on the phone will.
Future<void> openAppStore(BuildContext context, WidgetRef ref) async {
  final bool opened = await ref.read(openAppStoreProvider)();
  if (!opened && context.mounted) {
    showFailureSnackBar(
      context,
      const AppFailure(
        FailureKind.unknown,
        'Could not open the App Store. Search for Gym Tross there.',
      ),
    );
  }
}

/// Wraps the shell: checks once it is up, and again when the app comes back.
class UpdatePrompter extends ConsumerStatefulWidget {
  const UpdatePrompter({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<UpdatePrompter> createState() => _UpdatePrompterState();
}

class _UpdatePrompterState extends ConsumerState<UpdatePrompter>
    with WidgetsBindingObserver {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_run()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_run());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _run() async {
    if (_busy || !mounted || !ref.read(updateCheckEnabledProvider)) return;
    _busy = true;
    try {
      await ref.read(updateControllerProvider.notifier).check();
      if (!mounted) return;
      final UpdateState update = ref.read(updateControllerProvider);
      if (!update.available || !_mayInterrupt()) return;
      final bool claimed = await claimUpdatePrompt(
        update.latest!,
        ref.read(updateClockProvider)(),
      );
      if (!claimed || !mounted || !_mayInterrupt()) return;
      final bool? wanted = await showDialog<bool>(
        context: context,
        builder: (_) =>
            UpdateDialog(latest: update.latest!, installed: update.installed!),
      );
      if (wanted == true && mounted) await openAppStore(context, ref);
    } catch (_) {
      // A missed reminder is not worth an error in front of the desk.
    } finally {
      _busy = false;
    }
  }

  bool _mayInterrupt() {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;
    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    return focused == null ||
        focused.findAncestorStateOfType<EditableTextState>() == null;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Pops true for "Update".
class UpdateDialog extends StatelessWidget {
  const UpdateDialog({
    required this.latest,
    required this.installed,
    super.key,
  });

  final String latest;
  final String installed;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Update available'),
      scrollable: true,
      content: Text(
        'Version $latest is in the App Store. You have $installed.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Later'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Update'),
        ),
      ],
    );
  }
}
