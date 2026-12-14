// What every server-searched box shares: how long to wait for the typing to
// stop, and which state the list under the box should be showing meanwhile.
//
// Out-of-order replies are not this file's job: the provider behind each box
// drops an answer to anything but its latest question.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How long typing pauses before a search goes out.
const Duration kSearchDebounce = Duration(milliseconds: 300);

/// Sends the last thing typed once the typing stops. An emptied box is sent at
/// once: there is nothing to wait for.
class SearchDebounce {
  Timer? _timer;

  /// Whether a term is waiting to be sent.
  bool get isPending => _timer?.isActive ?? false;

  void run(String value, void Function(String value) send) {
    cancel();
    if (value.trim().isEmpty) {
      send(value);
      return;
    }
    _timer = Timer(kSearchDebounce, () => send(value));
  }

  void cancel() => _timer?.cancel();
}

/// Turns a list provider's state into what the screen should show while its
/// search box is being typed in:
///
///  * a term that has no answer yet is loading, from the first keystroke;
///  * a re-read of the term on screen keeps its rows;
///  * an emptied box goes straight back to the unsearched rows.
///
/// Held by the screen's `State`, because it remembers the last answers.
class SearchView<T> {
  String _answered = '';
  AsyncValue<T>? _unsearched;
  Object? _unsearchedScope;

  /// [typed] is the box, [applied] the term [value] was asked for. [scope] is
  /// everything else the list is filtered by, so rows held from one filter are
  /// never shown under another.
  AsyncValue<T> resolve({
    required AsyncValue<T> value,
    required String typed,
    required String applied,
    Object? scope,
  }) {
    final String term = typed.trim();
    final bool settled = !value.isLoading && !value.hasError && value.hasValue;
    if (settled) {
      _answered = applied;
      if (applied.isEmpty) {
        _unsearched = value;
        _unsearchedScope = scope;
      }
    }
    // A failure is shown as one, including while Riverpod retries it.
    final bool failed = value.hasError && (!value.isLoading || value.retrying);

    if (term != applied) {
      return AsyncLoading<T>();
    }
    if (applied == _answered || failed) {
      return value;
    }
    if (term.isEmpty && _unsearched != null && _unsearchedScope == scope) {
      return _unsearched!;
    }
    return AsyncLoading<T>();
  }
}
