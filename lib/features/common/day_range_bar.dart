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

  /// The narrowest strip, at text scale 1, that takes the two buttons side by
  /// side.
  static const double _sideBySideWidth = 300;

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
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final Widget fromButton = _DayButton(
                key: ValueKey<String>('$keyPrefix-from'),
                label: 'From',
                day: from,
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
              );
              final Widget toButton = _DayButton(
                key: ValueKey<String>('$keyPrefix-to'),
                label: 'To',
                day: to,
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
              );
              // Side by side only where each half can hold a whole date at
              // the current text size.
              if (box.maxWidth <
                  MediaQuery.textScalerOf(context).scale(_sideBySideWidth)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Brand.spaceSm,
                  children: <Widget>[fromButton, toButton],
                );
              }
              return Row(
                spacing: Brand.spaceSm,
                children: <Widget>[
                  Expanded(child: fromButton),
                  Expanded(child: toButton),
                ],
              );
            },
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

/// "From" or "To" over its date, so the date is never the part that is cut.
class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.label,
    required this.day,
    required this.onPressed,
    super.key,
  });

  final String label;
  final DateTime day;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: Brand.spaceSm + Brand.spaceXs,
          vertical: Brand.spaceXs + 2,
        ),
      ),
      onPressed: onPressed,
      child: Row(
        children: <Widget>[
          const Icon(Icons.calendar_today_outlined, size: 18),
          const SizedBox(width: Brand.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(label, style: theme.textTheme.labelSmall),
                Text(formatPlainDate(day)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
