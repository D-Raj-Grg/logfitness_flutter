// Placeholder rows for a list's first load: the shape of what is coming, in
// place of a lone spinner.
//
// The pulse is deliberately finite -- a couple of breaths, then still. It does
// not start on a hidden shell destination (an `IndexedStack` keeps those
// ticking) or with animations turned off, and a test's `pumpAndSettle` can
// finish.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/motion.dart';

class SkeletonRows extends StatefulWidget {
  const SkeletonRows({
    this.count = 8,
    this.leading = 0,
    this.horizontalPadding = Brand.spaceMd,
    super.key,
  });

  final int count;

  /// The size of the round mark on the left, or zero for rows without one.
  final double leading;

  final double horizontalPadding;

  @override
  State<SkeletonRows> createState() => _SkeletonRowsState();
}

class _SkeletonRowsState extends State<SkeletonRows>
    with SingleTickerProviderStateMixin {
  static const int _breaths = 3;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900) * _breaths,
  );
  late final Animation<double> _opacity = _controller.drive(
    Animatable<double>.fromCallback(
      (double t) => 0.75 + 0.25 * math.cos(2 * math.pi * _breaths * t),
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.enabled(context) && Visibility.of(context)) {
      if (!_controller.isAnimating && !_controller.isCompleted) {
        _controller.forward();
      }
    } else {
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color tint = Theme.of(context).colorScheme.surfaceContainerHighest;

    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(Brand.radiusSmall),
        ),
      ),
    );

    return Semantics(
      key: asyncLoadingKey,
      label: 'Loading',
      child: FadeTransition(
        opacity: _opacity,
        child: Column(
          children: <Widget>[
            for (int i = 0; i < widget.count; i++)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.horizontalPadding,
                  vertical: Brand.spaceMd,
                ),
                child: Row(
                  children: <Widget>[
                    if (widget.leading > 0) ...<Widget>[
                      Container(
                        width: widget.leading,
                        height: widget.leading,
                        decoration: BoxDecoration(
                          color: tint,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: Brand.spaceSm + Brand.spaceXs),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          bar(i.isEven ? 0.55 : 0.45, Brand.spaceMd),
                          const SizedBox(height: Brand.spaceSm),
                          bar(
                            i.isEven ? 0.7 : 0.8,
                            Brand.spaceSm + Brand.spaceXs,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
