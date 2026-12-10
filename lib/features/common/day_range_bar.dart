// The date controls above a list of days: what window is showing, a From and a
// To, and the quick ranges.
//
// Two screens carry the same strip -- the drawer's collection sheet and "Who
// came" -- and the console draws both from the same shape (`DayRangePicker`,
// `PaymentsFilters`), so the strip is one widget here. It is deliberately dumb:
// it owns no window and applies no rules. The caller hands it the dates to
// show and what to do when one is picked, which is where `DayWindow` (the From
// / To rules) and each screen's own quirks (the drawer's open "today") live.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';

/// One quick-range chip.
@immutable
class DayRangeChip {
  const DayRangeChip({
    required this.id,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  /// Part of the chip's widget key (`<keyPrefix>-chip-<id>`).
  final String id;

  final String label;
  final bool selected;
  final VoidCallback onSelected;
}

class DayRangeBar extends StatelessWidget {
  const DayRangeBar({
    required this.keyPrefix,
    required this.title,
    required this.from,
    required this.to,
    required this.today,
    required this.onFromPicked,
    required this.onToPicked,
    required this.chips,
    super.key,
  });

  /// Namespaces the widget keys, so two screens' strips never collide in a
  /// shell that keeps both mounted.
  final String keyPrefix;

  /// The window in words: "Today", a day, or "A – B".
  final String title;

  /// The dates the two buttons show.
  final DateTime from;
  final DateTime to;

  /// The org's today, from `todayInOrgTimezone()`. The pickers stop here: a
  /// day that has not happened has no takings and no visitors.
  final DateTime today;

  /// A date was picked, already pinned to UTC midnight (`plain_date.dart`).
  final ValueChanged<DateTime> onFromPicked;
  final ValueChanged<DateTime> onToPicked;

  final List<DayRangeChip> chips;

  /// `showDatePicker` wants local dates; the values here are UTC-midnight
  /// days. Same year, month and day either way.
  static DateTime _local(DateTime day) =>
      DateTime(day.year, day.month, day.day);

  Future<DateTime?> _pick(
    BuildContext context, {
    required DateTime initial,
    required DateTime first,
    required DateTime last,
  }) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _local(initial),
      firstDate: _local(first),
      lastDate: _local(last),
    );
    // Pinned to UTC midnight so no offset can move the day (`plain_date.dart`).
    return picked == null ? null : plainDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            key: ValueKey<String>('$keyPrefix-title'),
            style: theme.textTheme.titleLarge,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: Brand.spaceSm),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  key: ValueKey<String>('$keyPrefix-from'),
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    'From ${formatPlainDate(from)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () async {
                    final DateTime? picked = await _pick(
                      context,
                      initial: from,
                      first: DateTime(today.year - 3),
                      // The console caps From at To...
                      last: to,
                    );
                    if (picked != null) {
                      onFromPicked(picked);
                    }
                  },
                ),
              ),
              const SizedBox(width: Brand.spaceSm),
              Expanded(
                child: OutlinedButton.icon(
                  key: ValueKey<String>('$keyPrefix-to'),
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    'To ${formatPlainDate(to)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () async {
                    final DateTime? picked = await _pick(
                      context,
                      initial: to,
                      // ...and floors To at From.
                      first: from,
                      last: today,
                    );
                    if (picked != null) {
                      onToPicked(picked);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: Brand.spaceSm),
          Wrap(
            spacing: Brand.spaceSm,
            children: <Widget>[
              for (final DayRangeChip chip in chips)
                ChoiceChip(
                  key: ValueKey<String>('$keyPrefix-chip-${chip.id}'),
                  label: Text(chip.label),
                  selected: chip.selected,
                  onSelected: (_) => chip.onSelected(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
