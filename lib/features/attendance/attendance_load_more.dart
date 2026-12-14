// The foot of a paged attendance list: how much has been read, and the way to
// read more.
//
// A button rather than endless scroll on purpose. Both lists using this are
// short-lived reads inside something else (a member's tab, a day's log), the
// button states the true total beside what is loaded, and a failed page needs
// somewhere to say so and offer a retry that a scroll listener has no place
// for.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/features/attendance/attendance_log_controller.dart';

class AttendanceLoadMore extends StatelessWidget {
  const AttendanceLoadMore({
    required this.state,
    required this.noun,
    required this.onLoadMore,
    super.key,
  });

  final AttendanceLogState state;

  /// What the rows are, for "Showing 50 of 183 {noun}": "check-ins", "visits".
  final String noun;

  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(Brand.spaceMd),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'Showing ${state.rows.length} of ${state.total} $noun',
            key: const ValueKey<String>('attendance-showing'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (state.loadingMore)
            const Padding(
              padding: EdgeInsets.only(top: Brand.spaceSm),
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (state.hasMore)
            TextButton(
              key: const ValueKey<String>('attendance-load-more'),
              onPressed: onLoadMore,
              child: const Text('Show more'),
            ),
        ],
      ),
    );
  }
}
