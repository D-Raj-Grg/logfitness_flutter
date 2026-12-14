// One tab of the member profile: its loading, failed, empty and loaded states,
// every one of them scrollable so the header can be scrolled away over it and
// the tab pulled to refresh.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';

class MemberTabView<T> extends StatelessWidget {
  const MemberTabView({
    required this.value,
    required this.onRefresh,
    required this.onRetry,
    required this.data,
    this.isEmpty,
    this.emptyMessage = 'Nothing here yet.',
    this.skeleton = const SkeletonRows(count: 5),
    super.key,
  });

  final AsyncValue<T> value;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;

  /// Must return a scrollable.
  final Widget Function(T value) data;
  final bool Function(T value)? isEmpty;
  final String emptyMessage;
  final Widget skeleton;

  static Widget _scrolls(Widget child) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    children: <Widget>[child],
  );

  Widget _body() {
    // Rows already read stay up while they are read again.
    if (value.hasValue && !value.hasError) {
      final T loaded = value.value as T;
      return isEmpty?.call(loaded) ?? false
          ? _scrolls(EmptyView(message: emptyMessage))
          : data(loaded);
    }
    // A failed read being retried says so now, not after the last attempt.
    if (value.hasError && (!value.isLoading || value.retrying)) {
      return _scrolls(
        Padding(
          padding: const EdgeInsets.all(Brand.spaceMd),
          child: FailureView(
            failure: mapError(value.error!, value.stackTrace),
            onRetry: onRetry,
          ),
        ),
      );
    }
    return _scrolls(skeleton);
  }

  @override
  Widget build(BuildContext context) =>
      RefreshIndicator(onRefresh: onRefresh, child: _body());
}
