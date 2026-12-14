// What the daily screens share, so a gutter or an empty state is decided once:
// the search row, the count line, row padding, the list's loading / empty /
// failed states and the floating button that gets out of the way.
//
// Everything sits on a [Brand.spaceMd] side gutter.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/common/motion.dart';

/// Above and below the content of a list row.
const double kListRowVerticalPadding = Brand.spaceSm + Brand.spaceXs;

/// Bottom padding for a list with no floating button over it.
const double kListBottomPadding = Brand.spaceXl;

/// The search box, with the filter button (or nothing) beside it.
class ListSearchRow extends StatelessWidget {
  const ListSearchRow({
    required this.controller,
    required this.hintText,
    required this.onClear,
    this.onSubmitted,
    this.onChanged,
    this.keyboardType,
    this.onTapOutside,
    this.fieldKey,
    this.trailing,
    super.key,
  });

  final TextEditingController controller;
  final String hintText;

  /// After the box has been emptied by its own button.
  final VoidCallback onClear;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final TapRegionCallback? onTapOutside;
  final Key? fieldKey;

  /// A 48 px icon button at the right edge.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        // A 24 px glyph sits 12 px inside its 48 px button, so this puts it on
        // the gutter.
        trailing == null ? Brand.spaceMd : Brand.spaceXs,
        Brand.spaceXs,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            // Rebuilds on typing so the clear button appears as soon as there
            // is something to clear, not only after the next submit.
            child: ListenableBuilder(
              listenable: controller,
              builder: (BuildContext context, _) => TextField(
                key: fieldKey,
                controller: controller,
                keyboardType: keyboardType,
                textInputAction: TextInputAction.search,
                onTapOutside: onTapOutside,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: hintText,
                  suffixIcon: controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            controller.clear();
                            onClear();
                          },
                        ),
                ),
              ),
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: Brand.spaceXs),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// The muted line over a list: how many, or what the figures are. It keeps its
/// height while [text] is null so the list does not jump when it arrives.
class ListCountLine extends StatelessWidget {
  const ListCountLine(this.text, {this.textKey, super.key});

  final String? text;
  final Key? textKey;

  static TextStyle? styleOf(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: Brand.spaceXl),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: Brand.spaceMd),
      child: text == null
          ? null
          : Text(text!, key: textKey, style: styleOf(context)),
    );
  }
}

/// A thin progress line over rows that are being re-read.
class RefetchLine extends StatelessWidget {
  const RefetchLine({
    required this.active,
    required this.child,
    this.fit = StackFit.expand,
    super.key,
  });

  /// [StackFit.passthrough] for rows inside something that scrolls.
  final StackFit fit;
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: fit,
      children: <Widget>[
        child,
        if (active)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              minHeight: 2,
              // Still, not sliding, when animations are off.
              value: Motion.enabled(context) ? null : 1,
            ),
          ),
      ],
    );
  }
}

enum _Phase { loading, failed, empty, data }

/// A whole-screen list's states. Unlike [AsyncValueView]:
///
///  * a re-read (filter, sort, search, pull) keeps the old rows under a
///    [RefetchLine] instead of blanking them;
///  * the failed and empty states scroll, so a [RefreshIndicator] above this
///    can still be pulled;
///  * each state fades in over the last.
class AsyncListView<T> extends StatelessWidget {
  const AsyncListView({
    required this.value,
    required this.data,
    required this.isEmpty,
    required this.emptyMessage,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyAction,
    this.onRetry,
    this.skeleton,
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(T value) data;
  final bool Function(T value) isEmpty;
  final String emptyMessage;
  final IconData emptyIcon;
  final Widget? emptyAction;
  final VoidCallback? onRetry;

  /// Shown on a first load. A spinner when omitted.
  final Widget? skeleton;

  @override
  Widget build(BuildContext context) {
    final T? rows = value.value;
    final bool keep =
        value.isLoading && !value.hasError && rows != null && !isEmpty(rows);
    final _Phase phase = keep
        ? _Phase.data
        // A failed read Riverpod is retrying on its own is "loading" with an
        // error: say the failure now, not after the last attempt.
        : value.isLoading && !value.retrying
        ? _Phase.loading
        : value.hasError
        ? _Phase.failed
        : isEmpty(rows as T)
        ? _Phase.empty
        : _Phase.data;

    Widget scrolls(Widget child, ScrollPhysics physics) =>
        SingleChildScrollView(
          physics: physics,
          child: SizedBox(width: double.infinity, child: child),
        );

    return RefetchLine(
      active: keep,
      child: FadeIn(
        trigger: phase,
        child: switch (phase) {
          _Phase.loading => scrolls(
            skeleton ?? const LoadingView(),
            const NeverScrollableScrollPhysics(),
          ),
          _Phase.failed => scrolls(
            Padding(
              padding: const EdgeInsets.all(Brand.spaceMd),
              child: FailureView(
                failure: mapError(value.error!, value.stackTrace!),
                onRetry: onRetry,
              ),
            ),
            const AlwaysScrollableScrollPhysics(),
          ),
          _Phase.empty => scrolls(
            EmptyView(
              message: emptyMessage,
              icon: emptyIcon,
              action: emptyAction,
            ),
            const AlwaysScrollableScrollPhysics(),
          ),
          _Phase.data => data(rows as T),
        },
      ),
    );
  }
}

/// Folds the floating button away while the list below [child] is scrolled down,
/// and brings its label back on the way up.
class FabScrollListener extends StatelessWidget {
  const FabScrollListener({
    required this.extended,
    required this.child,
    super.key,
  });

  final ValueNotifier<bool> extended;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<UserScrollNotification>(
      onNotification: (UserScrollNotification notification) {
        if (notification.metrics.axis == Axis.vertical) {
          switch (notification.direction) {
            case ScrollDirection.reverse:
              // Not on a list too short to scroll: nothing is being covered
              // that a scroll could uncover.
              extended.value = notification.metrics.maxScrollExtent <= 0;
            case ScrollDirection.forward:
              extended.value = true;
            case ScrollDirection.idle:
              break;
          }
        }
        return false;
      },
      child: child,
    );
  }
}

/// An extended floating button that can shrink to its icon.
class CollapsingFab extends StatelessWidget {
  const CollapsingFab({
    required this.heroTag,
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.extended,
    super.key,
  });

  final Object heroTag;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final ValueNotifier<bool> extended;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: extended,
      builder: (BuildContext context, bool open, _) {
        final Widget text = open
            ? Padding(
                padding: const EdgeInsets.only(left: Brand.spaceSm),
                child: Text(label, maxLines: 1, softWrap: false),
              )
            : const SizedBox.shrink();
        return FloatingActionButton.extended(
          heroTag: heroTag,
          onPressed: onPressed,
          // Names the button once the words are gone. Always set: adding it
          // only when folded would rebuild the button and lose the animation.
          tooltip: label,
          // The gap travels with the label, and the sides are equal, so the
          // folded button is a square one.
          extendedIconLabelSpacing: 0,
          extendedPadding: const EdgeInsets.symmetric(
            horizontal: Brand.spaceMd,
          ),
          icon: Icon(icon),
          label: Motion.enabled(context)
              ? AnimatedSize(
                  duration: Motion.standard,
                  curve: Motion.curve,
                  alignment: Alignment.centerLeft,
                  child: text,
                )
              : text,
        );
      },
    );
  }
}
