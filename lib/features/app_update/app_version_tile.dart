// Settings' one row about the app itself: the version, and whether the App
// Store has a later one. On Android it is the version and nothing else.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/app_update/update_controller.dart';
import 'package:logfitness_flutter/features/app_update/update_prompt.dart';

const Key appVersionTileKey = ValueKey<String>('settings-app-version');
const Key appUpdateInfoKey = ValueKey<String>('settings-app-update-info');

const String kAutoUpdateHelp =
    'Your iPhone installs updates by itself when Settings > App Store > '
    'App Updates is on.';

class AppVersionTile extends ConsumerWidget {
  const AppVersionTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final bool enabled = ref.watch(updateCheckEnabledProvider);
    final String? version = ref.watch(appVersionProvider).value;
    final UpdateState update = ref.watch(updateControllerProvider);

    final String status = update.checking
        ? 'Checking...'
        : update.available
        ? 'Update available'
        : update.failed
        ? 'Could not check. Tap to retry'
        : update.latest != null
        ? 'Up to date'
        : 'Tap to check for updates';

    return ListTile(
      key: appVersionTileKey,
      dense: true,
      visualDensity: VisualDensity.compact,
      leading: Icon(
        enabled ? Icons.system_update_outlined : Icons.smartphone_outlined,
      ),
      title: Text(
        version == null ? 'Gym Tross' : 'Version $version',
        style: theme.textTheme.bodyLarge,
      ),
      subtitle: !enabled
          ? null
          : Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: update.available
                  ? TextStyle(color: theme.colorScheme.primary)
                  : null,
            ),
      trailing: !enabled
          ? null
          : IconButton(
              key: appUpdateInfoKey,
              tooltip: 'About updates',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.info_outline, size: 20),
              onPressed: () => unawaited(
                showDialog<void>(
                  context: context,
                  builder: (BuildContext context) => AlertDialog(
                    title: const Text('Automatic updates'),
                    scrollable: true,
                    content: const Text(kAutoUpdateHelp),
                    actions: <Widget>[
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Got it'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      onTap: !enabled
          ? null
          : () => unawaited(
              update.available
                  ? openAppStore(context, ref)
                  : ref
                        .read(updateControllerProvider.notifier)
                        .check(manual: true),
            ),
    );
  }
}
