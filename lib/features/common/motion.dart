// The app's motion, in one place: how long, which curve, and the one rule that
// it all stops when the phone asks for less of it
// (`MediaQuery.disableAnimations`). Short, ease-out, no bounce.
import 'package:flutter/material.dart';

abstract final class Motion {
  /// Things leaving, and small things arriving.
  static const Duration quick = Duration(milliseconds: 150);

  /// A screen or a list arriving.
  static const Duration standard = Duration(milliseconds: 220);

  static const Curve curve = Curves.easeOutCubic;

  static bool enabled(BuildContext context) =>
      !MediaQuery.disableAnimationsOf(context);
}

/// Fades [child] in again each time [trigger] changes. The child itself is
/// never rebuilt from scratch, so an [IndexedStack] under this keeps its state.
class FadeIn extends StatefulWidget {
  const FadeIn({required this.trigger, required this.child, super.key});

  final Object trigger;
  final Widget child;

  @override
  State<FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<FadeIn> with SingleTickerProviderStateMixin {
  // Starts finished: the first build is not a transition.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.standard,
    value: 1,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Motion.curve,
  );

  @override
  void didUpdateWidget(FadeIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger && Motion.enabled(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _opacity, child: widget.child);
}

/// Eases an optional full-width row in and out of a column, so what is under
/// it slides rather than jumps.
class Reveal extends StatelessWidget {
  const Reveal({this.child, super.key});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final Widget content =
        child ?? const SizedBox(width: double.infinity, height: 0);
    if (!Motion.enabled(context)) {
      return content;
    }
    return AnimatedSize(
      duration: Motion.standard,
      curve: Motion.curve,
      alignment: Alignment.topLeft,
      child: AnimatedSwitcher(
        duration: Motion.standard,
        reverseDuration: Motion.quick,
        switchInCurve: Motion.curve,
        child: content,
      ),
    );
  }
}
