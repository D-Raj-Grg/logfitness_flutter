// The freeze sheet and the "frozen" status tile of the Actions tab.
//
// Why a file of their own: `membership_action_panel.dart` is the gate for every
// corrective action and was already long; the freeze sheet is a self-contained
// form with its own state (a note field and its presets) and nothing in it
// decides who may act. The panel decides *whether* to offer a freeze and *what
// to do* with the answer; this file only asks the desk to confirm the booking
// and says what a running freeze looks like. Moved out of the panel unchanged
// (Task 2.1 review); the wording is the console's `FreezeForm`
// (`membership-status-forms.tsx`) and `Current plan` card.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/memberships/membership.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/memberships/freeze_line.dart';

const Key frozenStatusKey = Key('membership-frozen-status');
const Key freezeNotesKey = Key('membership-freeze-notes');
const Key freezeSubmitKey = Key('membership-freeze-submit');

/// The one line a frozen membership owes the desk: how long it was booked
/// for, how much is left, and when it resumes. The console's "Days left" and
/// "Resumes" rows of the Current plan card.
class FrozenStatusTile extends StatelessWidget {
  const FrozenStatusTile({
    required this.membership,
    required this.today,
    super.key,
  });

  final Membership membership;
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final DateTime? until = membership.frozenUntil;
    return ListTile(
      key: frozenStatusKey,
      leading: Icon(Icons.ac_unit, color: theme.colorScheme.primary),
      title: Text(
        frozenDaysLine(membership, today ?? todayInOrgTimezone()),
        style: theme.textTheme.titleSmall,
      ),
      subtitle: Text(
        until == null
            // An old freeze, from before a freeze carried a resume date. The
            // sweep will not touch it; only staff end it.
            ? 'No end date, unfreeze by hand'
            : 'Resumes ${formatPlainDate(until)}',
        style: theme.textTheme.bodySmall,
      ),
    );
  }
}

/// The answers actually given for a freeze, one tap each. The console's
/// `ReasonField` presets, in its order.
const List<String> _freezeNotePresets = <String>[
  'Travelling',
  'Injury',
  'Medical leave',
  'Exams',
];

/// The freeze sheet: a fixed length, not a picked one.
///
/// A freeze is booked for the plan's free freeze days capped at 7, once per
/// membership, so there is nothing to choose except the note. What the sheet
/// is for is saying exactly what will happen before the desk agrees: the
/// resume date, and how far the end date moves -- the console's `FreezeForm`
/// summary, copied. A sheet and not an `AlertDialog` for the same reason the
/// message sheet is: a note field and a keyboard do not fit in a dialog.
///
/// Pops the note (possibly empty) when the desk confirms, or nothing when
/// they back out. Empty versus null is the difference between "freeze with no
/// note" and "did not freeze".
class FreezeSheet extends StatefulWidget {
  const FreezeSheet({required this.membership, required this.today, super.key});

  final Membership membership;

  /// The gym's today.
  final DateTime today;

  @override
  State<FreezeSheet> createState() => _FreezeSheetState();
}

class _FreezeSheetState extends State<FreezeSheet> {
  final TextEditingController _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    // The chips show which preset is in the box, so they rebuild with it.
    _notes.addListener(_onNotesChanged);
  }

  @override
  void dispose() {
    _notes
      ..removeListener(_onNotesChanged)
      ..dispose();
    super.dispose();
  }

  void _onNotesChanged() {
    if (mounted) setState(() {});
  }

  /// Tapping the preset that is already in the box clears it, so a mis-tap
  /// costs one tap rather than a text selection at the counter.
  void _togglePreset(String preset) {
    _notes.text = _notes.text.trim() == preset ? '' : preset;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final int days = freezeLength(widget.membership);
    final String unit = days == 1 ? 'day' : 'days';
    final DateTime resumes = freezeResumeDate(today: widget.today, days: days);
    final DateTime? end = widget.membership.endDate;
    final String current = _notes.text.trim();

    return Padding(
      // The keyboard's height, so the note and the button stay above it.
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Brand.spaceMd,
          0,
          Brand.spaceMd,
          Brand.spaceMd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('Freeze membership', style: theme.textTheme.titleLarge),
            const SizedBox(height: Brand.spaceXs),
            Text(
              'Pauses the membership for $days $unit, once per membership. It '
              'unfreezes on its own and the days are added to the end date.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Brand.spaceMd),
            Container(
              padding: const EdgeInsets.all(Brand.spaceMd),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(Brand.radiusMedium),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Text('$days', style: theme.textTheme.headlineMedium),
                      const SizedBox(width: Brand.spaceSm),
                      Text('$unit frozen', style: theme.textTheme.titleSmall),
                    ],
                  ),
                  Text(
                    'Active again ${formatPlainDate(resumes)}.'
                    '${end == null ? '' : ' End date moves '
                              '${formatPlainDate(end)} → '
                              '${formatPlainDate(end.add(Duration(days: days)))}.'}',
                    key: const Key('membership-freeze-preview'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Brand.spaceMd),
            Text('Notes (optional)', style: theme.textTheme.labelLarge),
            const SizedBox(height: Brand.spaceSm),
            Wrap(
              spacing: Brand.spaceSm,
              runSpacing: Brand.spaceSm,
              children: <Widget>[
                for (final String preset in _freezeNotePresets)
                  ChoiceChip(
                    label: Text(preset),
                    selected: current == preset,
                    onSelected: (_) => _togglePreset(preset),
                  ),
              ],
            ),
            const SizedBox(height: Brand.spaceSm),
            TextField(
              key: freezeNotesKey,
              controller: _notes,
              minLines: 2,
              maxLines: 4,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Pick one above, or write your own',
                border: OutlineInputBorder(),
              ),
            ),
            Text(
              'It unfreezes on its own after $days $unit. A membership can be '
              'frozen only once; unfreezing early credits only the days '
              'actually paused.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Brand.spaceMd),
            FilledButton(
              key: freezeSubmitKey,
              onPressed: () => Navigator.of(context).pop(_notes.text.trim()),
              child: Text('Freeze $days $unit'),
            ),
          ],
        ),
      ),
    );
  }
}
