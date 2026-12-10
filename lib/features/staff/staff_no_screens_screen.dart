// What a signed-in staff member sees when their role is offered none of this
// app's screens (a custom role with every relevant permission unticked).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';

const Key staffNoScreensSignOutKey = Key('staff-no-screens-sign-out');

class StaffNoScreensScreen extends ConsumerWidget {
  const StaffNoScreensScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Brand.spaceXl),
        child: Column(
          children: <Widget>[
            Icon(
              Icons.waving_hand_outlined,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: Brand.spaceMd),
            Text(
              'Your account has no screens in this app yet',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: Brand.spaceSm),
            Text(
              'You are signed in. Ask the gym owner if your role should '
              'include more.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Brand.spaceLg),
            OutlinedButton(
              key: staffNoScreensSignOutKey,
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).signOut(),
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }
}
