// The filter-and-sort button beside a list's search box, the entries of its
// menu, and the chip that says what is on.
//
// A menu hides what it holds, so the other two halves are not optional: the
// button wears a dot and [ActiveFilterChip] names the choice whenever the list
// is showing something other than its default.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:logfitness_flutter/app/brand.dart';

/// Bottom padding for a list under an extended floating button (56 high, with
/// its margin above and below), so the last row can scroll clear of it.
const double kListFabClearance = 56 + Brand.spaceMd * 2;

/// Each entry's value is what choosing it does.
class FilterMenuButton extends StatelessWidget {
  const FilterMenuButton({
    required this.active,
    required this.itemBuilder,
    super.key,
  });

  /// Whether the list is narrowed or reordered from its default.
  final bool active;

  final PopupMenuItemBuilder<VoidCallback> itemBuilder;

  @override
  Widget build(BuildContext context) {
    const Widget icon = Icon(Icons.filter_list);
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Filter and sort',
      icon: active ? const Badge(smallSize: 8, child: icon) : icon,
      style: IconButton.styleFrom(minimumSize: const Size.square(48)),
      onSelected: (VoidCallback choose) {
        unawaited(HapticFeedback.selectionClick());
        choose();
      },
      itemBuilder: itemBuilder,
    );
  }
}

/// The name over a group of entries.
PopupMenuEntry<VoidCallback> filterMenuHeading(
  BuildContext context,
  String label,
) {
  final ThemeData theme = Theme.of(context);
  return PopupMenuItem<VoidCallback>(
    enabled: false,
    height: Brand.spaceXl,
    child: Text(
      label,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// One checkable entry, with an optional figure on its right.
PopupMenuEntry<VoidCallback> filterMenuChoice({
  required String label,
  required bool checked,
  required VoidCallback onChosen,
  Widget? trailing,
  Key? key,
}) {
  return CheckedPopupMenuItem<VoidCallback>(
    key: key,
    value: onChosen,
    checked: checked,
    child: Row(
      children: <Widget>[
        Expanded(child: Text(label)),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: Brand.spaceSm),
          trailing,
        ],
      ],
    ),
  );
}

/// What is on, under the search row, with the way to turn it off.
class ActiveFilterChip extends StatelessWidget {
  const ActiveFilterChip({
    required this.label,
    required this.onRemoved,
    super.key,
  });

  final String label;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Brand.spaceMd),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InputChip(
          label: Text(label, overflow: TextOverflow.ellipsis),
          onDeleted: onRemoved,
          deleteButtonTooltipMessage: 'Clear filter and sort',
        ),
      ),
    );
  }
}
