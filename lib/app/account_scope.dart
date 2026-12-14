// The app's `ProviderScope`, thrown away when a different person signs in.
//
// Much of what the app reads is cached in providers that live as long as their
// scope, so signing out did not clear it, and the next person on a shared
// phone could be shown the last one's records. Listing the providers to
// invalidate would be wrong again the day one is added, so the whole scope is
// replaced: new container, new router, new widget state.
//
// The replacement happens when an account id arrives that differs from the
// last one this scope served, not on sign-out. Signed out there is only the
// login screen, and keeping the scope until then leaves the sign-out flow
// (which still has things to say, such as why an account was turned away)
// undisturbed. A token refresh, or the same person signing in again, changes
// nothing.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/retry_policy.dart';
import 'package:logfitness_flutter/app/theme_mode_controller.dart';

class AccountScope extends StatefulWidget {
  const AccountScope({
    required this.userIds,
    required this.initialUserId,
    required this.themeMode,
    required this.child,
    super.key,
  });

  /// The signed-in account's id on every auth change, `null` when signed out.
  final Stream<String?> userIds;

  /// Who is already signed in at launch.
  final String? initialUserId;

  /// The stored theme, read before the first frame.
  final ThemeMode themeMode;

  final Widget child;

  @override
  State<AccountScope> createState() => _AccountScopeState();
}

class _AccountScopeState extends State<AccountScope> {
  late String? _userId = widget.initialUserId;

  /// Follows the choice made in Settings, so a replaced scope keeps it.
  late ThemeMode _themeMode = widget.themeMode;

  late final StreamSubscription<String?> _subscription;
  int _account = 0;

  @override
  void initState() {
    super.initState();
    // An error on the auth stream is not a change of account; the providers
    // reading the same stream report it.
    _subscription = widget.userIds.listen(_onUserId, onError: (Object _) {});
  }

  void _onUserId(String? userId) {
    if (userId == null || userId == _userId) return;
    final bool replaces = _userId != null;
    _userId = userId;
    if (replaces) setState(() => _account++);
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      key: ValueKey<int>(_account),
      retry: appRetry,
      overrides: [themeModeStartupProvider.overrideWithValue(_themeMode)],
      child: Consumer(
        child: widget.child,
        builder: (BuildContext context, WidgetRef ref, Widget? child) {
          ref.listen<ThemeMode>(
            themeModeProvider,
            (_, ThemeMode next) => _themeMode = next,
          );
          return child!;
        },
      ),
    );
  }
}
