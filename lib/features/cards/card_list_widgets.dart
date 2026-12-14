// What the two card lists share: a search box that waits for the typing to
// stop, a row of filter chips, and a list that appends pages as it scrolls.
//
// THE SEARCH WAITS [kSearchDebounce], not for a submit key. The desk reads the number off
// the plastic one digit at a time ("00" finds 0001 to 0099), and the console
// searches as they type for the same reason; a search that waits for the
// keyboard's Search key makes the desk press it every time. The delay is the
// console's `CardStockSearch` debounce.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/cards/card_list_controllers.dart';
import 'package:logfitness_flutter/features/common/list_kit.dart';
import 'package:logfitness_flutter/features/common/search_view.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';

class CardSearchField extends StatefulWidget {
  const CardSearchField({
    required this.hint,
    required this.onSearch,
    this.controller,
    super.key,
  });

  final String hint;
  final ValueChanged<String> onSearch;

  /// Owned by the caller when it needs to clear the box ("Clear filters").
  final TextEditingController? controller;

  @override
  State<CardSearchField> createState() => _CardSearchFieldState();
}

class _CardSearchFieldState extends State<CardSearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  final SearchDebounce _debounce = SearchDebounce();

  @override
  void dispose() {
    _debounce.cancel();
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _changed(String value) {
    setState(() {});
    _debounce.run(value, widget.onSearch);
  }

  void _clear() {
    _debounce.cancel();
    _controller.clear();
    setState(() {});
    widget.onSearch('');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        Brand.spaceXs,
      ),
      child: TextField(
        key: const ValueKey<String>('card-search'),
        controller: _controller,
        textInputAction: TextInputAction.search,
        autocorrect: false,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: widget.hint,
          isDense: true,
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close),
                  onPressed: _clear,
                ),
        ),
        onChanged: _changed,
        onSubmitted: (String value) {
          _debounce.cancel();
          widget.onSearch(value);
        },
      ),
    );
  }
}

/// One chip per filter value, scrolling sideways.
class CardFilterChips<E extends Enum> extends StatelessWidget {
  const CardFilterChips({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    required this.keyPrefix,
    super.key,
  });

  final List<E> values;
  final E selected;
  final String Function(E value) label;
  final ValueChanged<E> onSelected;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: Brand.spaceMd),
      child: Row(
        children: <Widget>[
          for (final E value in values)
            Padding(
              padding: const EdgeInsets.only(right: Brand.spaceSm),
              child: FilterChip(
                key: ValueKey<String>('$keyPrefix-${value.name}'),
                label: Text(label(value)),
                selected: value == selected,
                onSelected: (_) => onSelected(value),
              ),
            ),
        ],
      ),
    );
  }
}

/// A paged list: a count line, pull-to-refresh, pages appended as the desk
/// scrolls, and an honest footer when a page fails.
class CardListView<T> extends StatefulWidget {
  const CardListView({
    required this.value,
    required this.itemBuilder,
    required this.noun,
    required this.emptyMessage,
    required this.onLoadMore,
    required this.onRefresh,
    required this.onRetry,
    this.emptyAction,
    super.key,
  });

  final AsyncValue<CardListState<T>> value;
  final Widget Function(BuildContext context, T row) itemBuilder;

  /// "card" or "member": "131 cards", "Showing 25 of 131".
  final String noun;
  final String emptyMessage;
  final Widget? emptyAction;
  final VoidCallback onLoadMore;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;

  @override
  State<CardListView<T>> createState() => _CardListViewState<T>();
}

class _CardListViewState<T> extends State<CardListView<T>> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) {
      return;
    }
    // Fetch before the list actually ends, so a scroll does not stop dead
    // waiting for a round trip. `loadMore` is a no-op when there is nothing
    // more or a fetch is already running, so firing early is cheap.
    if (widget.value.value?.appendFailure?.kind != FailureKind.rateLimited &&
        _scroll.position.maxScrollExtent - _scroll.position.pixels < 400) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CardListState<T>? state = widget.value.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _CountLine(noun: widget.noun, state: state),
        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.onRefresh,
            child: AsyncListView<CardListState<T>>(
              value: widget.value,
              onRetry: widget.onRetry,
              skeleton: const SkeletonRows(count: 6),
              isEmpty: (CardListState<T> s) => s.rows.isEmpty,
              emptyMessage: widget.emptyMessage,
              emptyAction: widget.emptyAction,
              data: (CardListState<T> s) => ListView.separated(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: s.rows.length + (_hasFooter(s) ? 1 : 0),
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, indent: Brand.spaceMd),
                itemBuilder: (BuildContext context, int index) {
                  if (index >= s.rows.length) {
                    return _Footer(
                      state: s,
                      onRetry: widget.onLoadMore,
                      theme: theme,
                    );
                  }
                  return widget.itemBuilder(context, s.rows[index]);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool _hasFooter(CardListState<T> s) =>
      s.loadingMore || s.appendFailure != null;
}

class _CountLine extends StatelessWidget {
  const _CountLine({required this.noun, required this.state});

  final String noun;
  final CardListState<dynamic>? state;

  @override
  Widget build(BuildContext context) {
    final CardListState<dynamic>? s = state;
    if (s == null || s.rows.isEmpty) {
      return const SizedBox(height: Brand.spaceSm + Brand.spaceXs);
    }

    // Both numbers, because "25" alone does not say whether the desk is
    // looking at the whole filter or the first page of it.
    final String text = s.rows.length >= s.total
        ? '${s.total} $noun${s.total == 1 ? '' : 's'}'
        : 'Showing ${s.rows.length} of ${s.total}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        Brand.spaceSm,
      ),
      child: Text(
        text,
        key: const ValueKey<String>('card-count'),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The end of the list: a spinner while the next page loads, or -- when it
/// failed -- the failure and a way to try again. A list that silently stops
/// growing is indistinguishable from one that has ended.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.state,
    required this.onRetry,
    required this.theme,
  });

  final CardListState<dynamic> state;
  final VoidCallback onRetry;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final failure = state.appendFailure;
    if (failure != null) {
      return Padding(
        key: const ValueKey<String>('card-list-append-failure'),
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: Column(
          children: <Widget>[
            Text(
              failure.message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            if (!failure.isRefusal)
              TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.all(Brand.spaceMd),
      child: Center(
        child: SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
