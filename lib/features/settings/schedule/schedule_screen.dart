// Settings -> Gym schedule (owner and manager).
//
// Port of the console's `/settings/schedule` page and `gym-schedule-forms.tsx`:
// the weekdays the gym is closed every week, and one-off holidays. Both are
// org-level, for every branch, and the members' attendance calendar reads them
// to show a closed day as "off" instead of "absent".
//
// Gated by `StaffCapability.manageGymSchedule`; the database enforces the same
// pair on every write (`add_org_holiday`, `remove_org_holiday`, and
// `set_org_setting` for `weekly_off`, the one key a manager may set), so a
// refusal that comes back anyway is shown in the console's own sentence.
//
// The two cards read and refresh independently on purpose. Saving the weekly
// days re-reads only the weekly days, and adding a holiday re-reads only the
// holiday list, so neither throws away what is half-typed in the other.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/orgs/org_schedule.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/plain_date.dart';
import 'package:logfitness_flutter/domain/validation/holiday_form.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/settings/schedule/schedule_providers.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// `HELPER` upstream: the sentence both cards end on.
const String _kHelper =
    "Members' attendance calendar shows these days as off instead of absent.";

const String _kRefusal =
    'Only an owner or manager can change the gym schedule.';

void _say(ScaffoldMessengerState messenger, String message) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({this.today, super.key});

  /// The gym's today, where the holiday date picker opens. Null means
  /// `todayInOrgTimezone()`; a test passes one so it does not depend on the
  /// clock it happens to run on.
  final DateTime? today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool allowed = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.manageGymSchedule);

    if (!allowed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Gym schedule')),
        body: const FailureView(
          failure: AppFailure(FailureKind.refused, _kRefusal),
        ),
      );
    }

    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Gym schedule')),
      body: ListView(
        padding: const EdgeInsets.all(Brand.spaceMd),
        children: <Widget>[
          Text(
            "The days the gym is closed. Members' attendance calendar shows "
            'these days as off instead of absent.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Brand.spaceMd),
          const _WeeklyOffCard(),
          const SizedBox(height: Brand.spaceMd),
          _HolidaysCard(today: today),
          const SizedBox(height: Brand.spaceXl),
        ],
      ),
    );
  }
}

/// A titled card, as on the rules form.
class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.title,
    required this.description,
    required this.children,
  });

  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Brand.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: Brand.spaceXs),
            Text(
              description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Brand.spaceSm),
            ...children,
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// weekly days off
// ---------------------------------------------------------------------------

class _WeeklyOffCard extends ConsumerWidget {
  const _WeeklyOffCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<int>?> weeklyOff = ref.watch(orgWeeklyOffProvider);

    return _CardShell(
      title: 'Weekly days off',
      description: 'The days the gym is closed every week. $_kHelper',
      children: <Widget>[
        AsyncValueView<List<int>?>(
          skeleton: const SkeletonBlocks(count: 2, padding: EdgeInsets.zero),
          value: weeklyOff,
          onRetry: () => ref.invalidate(orgWeeklyOffProvider),
          isEmpty: (List<int>? days) => days == null,
          emptyMessage: "Could not find this gym's settings.",
          data: (List<int>? days) => _WeeklyOffForm(
            // Rebuilt from what the database holds after every save.
            key: ValueKey<String>('weekly-off-form-${days!.join(',')}'),
            saved: days,
          ),
        ),
      ],
    );
  }
}

class _WeeklyOffForm extends ConsumerStatefulWidget {
  const _WeeklyOffForm({required this.saved, super.key});

  final List<int> saved;

  @override
  ConsumerState<_WeeklyOffForm> createState() => _WeeklyOffFormState();
}

class _WeeklyOffFormState extends ConsumerState<_WeeklyOffForm> {
  late final Set<int> _days = widget.saved.toSet();

  /// This form's own write. The shared busy flag disables every button while
  /// any write runs, but only the button that started it says "Saving...".
  bool _saving = false;

  Future<void> _save() async {
    // Taken before the await: a successful save re-reads the weekly days, which
    // replaces this form, and a snackbar needs a messenger that outlives it.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final ScheduleActionResult result = await ref
        .read(scheduleActionsProvider.notifier)
        .saveWeeklyOff(_days.toList()..sort());
    if (mounted) setState(() => _saving = false);

    switch (result) {
      case ScheduleActionSucceeded(:final String message):
        _say(messenger, message);
      case ScheduleActionFailed(:final AppFailure failure):
        if (mounted) showFailureSnackBar(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool busy = ref.watch(scheduleActionsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final Weekday day in kWeekdays)
          CheckboxListTile(
            key: ValueKey<String>('weekly-off-${day.iso}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            value: _days.contains(day.iso),
            title: Text(day.label),
            onChanged: (bool? on) => setState(() {
              if (on ?? false) {
                _days.add(day.iso);
              } else {
                _days.remove(day.iso);
              }
            }),
          ),
        const SizedBox(height: Brand.spaceSm),
        FilledButton(
          key: const ValueKey<String>('weekly-off-save'),
          onPressed: busy ? null : () => unawaited(_save()),
          child: Text(_saving ? 'Saving...' : 'Save weekly days off'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// holidays
// ---------------------------------------------------------------------------

class _HolidaysCard extends StatelessWidget {
  const _HolidaysCard({this.today});

  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      title: 'Holidays',
      description:
          'One-off days the gym is closed, for every branch. $_kHelper',
      children: <Widget>[
        _AddHolidayForm(today: today),
        const SizedBox(height: Brand.spaceMd),
        const _HolidayList(),
      ],
    );
  }
}

class _AddHolidayForm extends ConsumerStatefulWidget {
  const _AddHolidayForm({this.today});

  final DateTime? today;

  @override
  ConsumerState<_AddHolidayForm> createState() => _AddHolidayFormState();
}

class _AddHolidayFormState extends ConsumerState<_AddHolidayForm> {
  final TextEditingController _name = TextEditingController();
  DateTime? _date;
  Map<HolidayField, String> _errors = <HolidayField, String>{};

  /// This form's own write; see the weekly form.
  bool _adding = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    // The gym's day, not the phone's: the picker pre-selects `initialDate`, so
    // OK on an untouched picker commits it, and a phone on another timezone
    // (or left on UTC) would close the gym's yesterday or tomorrow for every
    // member's attendance calendar. `plainDate` reads the calendar day off
    // either shape (a UTC-midnight date or a local one) without converting it.
    final DateTime shown = plainDate(
      _date ?? widget.today ?? todayInOrgTimezone(),
    );
    final DateTime earliest = DateTime(2000);
    final DateTime latest = DateTime(2100, 12, 31);
    DateTime initial = DateTime(shown.year, shown.month, shown.day);
    if (initial.isAfter(latest)) initial = latest;
    if (initial.isBefore(earliest)) initial = earliest;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: latest,
    );
    if (picked != null && mounted) {
      // Pinned to UTC midnight so no offset can move the day.
      setState(() => _date = plainDate(picked));
    }
  }

  Future<void> _add() async {
    final HolidayValidation result = validateHoliday(
      onDate: _date,
      name: _name.text,
    );
    setState(() => _errors = result.errors);
    if (!result.isValid) return;

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _adding = true);
    final ScheduleActionResult outcome = await ref
        .read(scheduleActionsProvider.notifier)
        .addHoliday(result.onDate!, result.name!);
    if (!mounted) return;
    setState(() => _adding = false);

    switch (outcome) {
      case ScheduleActionSucceeded(:final String message):
        // The next holiday starts empty.
        _name.clear();
        setState(() {
          _date = null;
          _errors = <HolidayField, String>{};
        });
        _say(messenger, message);
      case ScheduleActionFailed(:final AppFailure failure):
        // What was typed stays, so it can be fixed rather than retyped.
        showFailureSnackBar(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool busy = ref.watch(scheduleActionsProvider);
    final DateTime? date = _date;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InkWell(
          key: const ValueKey<String>('holiday-date'),
          borderRadius: BorderRadius.circular(Brand.radiusMedium),
          onTap: () => unawaited(_pickDate()),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Date',
              errorText: _errors[HolidayField.date],
              suffixIcon: const Icon(Icons.calendar_today_outlined),
            ),
            child: Text(
              date == null ? 'Choose a date' : formatPlainDate(date),
              style: date == null
                  ? theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    )
                  : theme.textTheme.bodyLarge,
            ),
          ),
        ),
        const SizedBox(height: Brand.spaceMd),
        TextField(
          key: const ValueKey<String>('holiday-name'),
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: <TextInputFormatter>[
            LengthLimitingTextInputFormatter(kMaxHolidayNameLength),
          ],
          decoration: InputDecoration(
            labelText: 'Name',
            hintText: 'e.g. Dashain',
            errorText: _errors[HolidayField.name],
          ),
        ),
        const SizedBox(height: Brand.spaceMd),
        FilledButton(
          key: const ValueKey<String>('holiday-add'),
          onPressed: busy ? null : () => unawaited(_add()),
          child: Text(_adding ? 'Adding...' : 'Add holiday'),
        ),
      ],
    );
  }
}

class _HolidayList extends ConsumerWidget {
  const _HolidayList();

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    OrgHoliday holiday,
  ) async {
    // Taken before the await: removing re-reads the list, which replaces this
    // row, and a snackbar needs a messenger that outlives it.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final ScheduleActionResult result = await ref
        .read(scheduleActionsProvider.notifier)
        .removeHoliday(holiday.id);

    switch (result) {
      case ScheduleActionSucceeded(:final String message):
        _say(messenger, message);
      case ScheduleActionFailed(:final AppFailure failure):
        if (context.mounted) showFailureSnackBar(context, failure);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<OrgHoliday>> holidays = ref.watch(
      orgHolidaysProvider,
    );
    final bool busy = ref.watch(scheduleActionsProvider);

    return AsyncValueView<List<OrgHoliday>>(
      skeleton: const SkeletonRows(count: 3, horizontalPadding: 0),
      value: holidays,
      onRetry: () => ref.invalidate(orgHolidaysProvider),
      isEmpty: (List<OrgHoliday> rows) => rows.isEmpty,
      emptyMessage: 'No holidays yet.',
      data: (List<OrgHoliday> rows) => Column(
        children: <Widget>[
          for (final OrgHoliday holiday in rows)
            ListTile(
              key: ValueKey<String>('holiday-${holiday.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(holiday.name),
              subtitle: Text(formatPlainDate(holiday.onDate)),
              trailing: IconButton(
                key: ValueKey<String>('holiday-remove-${holiday.id}'),
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Remove ${holiday.name}',
                onPressed: busy
                    ? null
                    : () => unawaited(_remove(context, ref, holiday)),
              ),
            ),
        ],
      ),
    );
  }
}
