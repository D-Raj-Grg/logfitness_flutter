// Re-reads the Phone screen on a timer, for as long as somebody is looking at
// it and not a moment longer.
//
// The programme rule (parallel-rules.md, "Polling, not realtime"): a 45 s poll
// runs only while the destination is the one on screen AND the app is in the
// foreground. The staff shell keeps every visited destination mounted in an
// `IndexedStack`, so a screen cannot tell from its own build whether anyone can
// see it -- `isStaffDestinationActive` is the signal, and this widget is the one
// place the Phone feature reads it for a timer.
//
// Three more reasons a tick can be skipped, all the same idea (nobody is
// looking): the app is backgrounded (`AppLifecycleListener`, Flutter 3.13+;
// `WidgetsBindingObserver` is the pre-3.x idiom CLAUDE.md warns about), the
// destination is not Phone, or a screen is pushed over this one -- the thread
// polls itself, and two timers reading the same inbox is one too many.
//
// Two refreshes happen off the timer, because the timer alone would leave the
// screen stale for up to 45 s at exactly the moment it matters: when the app
// comes back to the foreground, and when Phone becomes the destination on
// screen. Both are the phone's equivalent of the web's `window.focus`.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';

/// How often the Phone screen re-reads itself. 45 s, the console's fallback
/// interval (global-constraints, "Polling, not realtime").
const Duration kPhonePollInterval = Duration(seconds: 45);

class PhonePoller extends ConsumerStatefulWidget {
  const PhonePoller({
    required this.onPoll,
    required this.child,
    this.onPhoneDestination = true,
    super.key,
  });

  /// True for a screen inside the Phone destination, which the shell keeps
  /// mounted while hidden. False for a pushed screen (a thread, reached from
  /// Requests or a member too): being on top is then what "visible" means.
  final bool onPhoneDestination;

  /// Re-reads whatever is on screen. Its failures are the caller's to decide
  /// about; a poll that fails leaves what is shown and the next tick tries
  /// again.
  final Future<void> Function() onPoll;

  final Widget child;

  @override
  ConsumerState<PhonePoller> createState() => _PhonePollerState();
}

class _PhonePollerState extends ConsumerState<PhonePoller> {
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  // `lifecycleState` is null until the engine reports one (always, in a widget
  // test); nothing has paused the app if it has not said so.
  bool _resumed =
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  bool get _active =>
      !widget.onPhoneDestination ||
      ref.read(activeStaffDestinationProvider) == kPhoneDestinationId;

  /// Not covered by another route. A screen pushed over this one is not
  /// "current"; before the first frame there is no route yet and it counts.
  bool get _onTop => ModalRoute.of(context)?.isCurrent ?? true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (AppLifecycleState next) {
        final bool resumed = next == AppLifecycleState.resumed;
        if (resumed == _resumed) return;
        _resumed = resumed;
        if (resumed) _pollNow();
        _syncTimer();
      },
    );
    ref.listenManual<String>(activeStaffDestinationProvider, (
      String? previous,
      String next,
    ) {
      final bool becameActive =
          widget.onPhoneDestination &&
          next == kPhoneDestinationId &&
          previous != kPhoneDestinationId;
      if (becameActive) _pollNow();
      _syncTimer();
    });
    _syncTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// A timer exists exactly while a tick could do something: the app is
  /// foregrounded and Phone is on show. [_onTop] is checked per tick because it
  /// changes with a push, which nothing here is told about.
  void _syncTimer() {
    final bool shouldRun = _resumed && _active;
    if (shouldRun && _timer == null) {
      _timer = Timer.periodic(kPhonePollInterval, (_) => _tick());
    } else if (!shouldRun) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _tick() {
    if (!mounted || !_resumed || !_active || !_onTop) return;
    unawaited(widget.onPoll());
  }

  void _pollNow() {
    if (!mounted || !_resumed || !_active || !_onTop) return;
    unawaited(widget.onPoll());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
