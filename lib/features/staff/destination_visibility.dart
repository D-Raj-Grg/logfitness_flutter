// Tells a polling screen whether anybody is looking at it.
//
// The shell keeps destinations mounted in an `IndexedStack`, so being built is
// not being seen. A screen is on screen while its destination is the active
// one, the app is in the foreground, and no other route covers it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';

mixin DestinationVisibility<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  /// The `StaffDestination.id` this screen sits behind.
  String get destinationId;

  /// Called after the first build with where the screen starts, then on every
  /// change. [first] is true for the first call only: the screen's own first
  /// load is under way then, so there is nothing to re-read.
  ///
  /// Never called during a build, so it may write to a provider.
  void onVisibilityChanged(bool visible, {required bool first});

  late final AppLifecycleListener _lifecycle;
  late final ProviderSubscription<String> _active;
  bool _foreground = true;
  bool _routeCurrent = true;
  bool? _reported;

  @override
  void initState() {
    super.initState();
    final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _lifecycle = AppLifecycleListener(
      onStateChange: (AppLifecycleState state) {
        _foreground = state == AppLifecycleState.resumed;
        _report();
      },
    );
    _active = ref.listenManual<String>(
      activeStaffDestinationProvider,
      (_, _) => _report(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Depending on the route is what brings this back when it is covered or
    // uncovered.
    _routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    _report();
  }

  void _report() {
    // A microtask, because a route change arrives in the middle of a build.
    scheduleMicrotask(() {
      if (!mounted) return;
      final bool visible =
          _foreground && _routeCurrent && _active.read() == destinationId;
      if (visible == _reported) return;
      final bool first = _reported == null;
      _reported = visible;
      onVisibilityChanged(visible, first: first);
    });
  }

  @override
  void dispose() {
    _active.close();
    _lifecycle.dispose();
    super.dispose();
  }
}
