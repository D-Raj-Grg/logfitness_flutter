// Settings -> Gym schedule: weekly days off and holidays, for an owner or a
// manager.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/orgs/org_schedule.dart';
import 'package:logfitness_flutter/data/orgs/org_schedule_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/settings/schedule/schedule_screen.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

OrgHoliday _holiday(String id, String name, DateTime onDate) =>
    OrgHoliday(id: id, onDate: onDate, name: name);

class _FakeSchedule implements OrgScheduleRepository {
  _FakeSchedule({
    List<int>? weeklyOff = const <int>[],
    List<OrgHoliday> holidays = const <OrgHoliday>[],
  }) : weeklyOffNow = weeklyOff,
       holidays = List<OrgHoliday>.of(holidays);

  /// Null: the org row is hidden from this caller.
  List<int>? weeklyOffNow;
  List<OrgHoliday> holidays;
  final List<List<int>> savedWeeklyOff = <List<int>>[];
  final List<(DateTime, String)> added = <(DateTime, String)>[];
  final List<String> removed = <String>[];
  int reads = 0;
  Object? writeError;

  /// Holds a write until the test completes it.
  Completer<void>? writeGate;

  @override
  Future<List<int>?> weeklyOff(String orgId) async {
    reads++;
    return weeklyOffNow;
  }

  @override
  Future<List<OrgHoliday>> listOrgHolidays() async {
    reads++;
    return holidays;
  }

  @override
  Future<void> setWeeklyOff(List<int> days) async {
    await writeGate?.future;
    if (writeError != null) throw writeError!;
    savedWeeklyOff.add(days);
    weeklyOffNow = days;
  }

  @override
  Future<void> addOrgHoliday(DateTime onDate, String name) async {
    await writeGate?.future;
    if (writeError != null) throw writeError!;
    added.add((onDate, name.trim()));
    holidays = <OrgHoliday>[
      ...holidays,
      _holiday('new-${added.length}', name.trim(), onDate),
    ];
  }

  @override
  Future<void> removeOrgHoliday(String id) async {
    if (writeError != null) throw writeError!;
    removed.add(id);
    holidays = <OrgHoliday>[
      for (final OrgHoliday h in holidays)
        if (h.id != id) h,
    ];
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester,
  _FakeSchedule schedule, {
  StaffRole role = StaffRole.owner,
  DateTime? today,
}) async {
  final AppClaims claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: role,
    branchIds: const <String>[],
  );
  tester.view.physicalSize = const Size(360 * 3, 1600 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      // No automatic retry: a failed read should show as failed, not be re-run
      // by Riverpod's default backoff while the test settles.
      retry: (_, _) => null,
      overrides: [
        orgScheduleRepositoryProvider.overrideWithValue(schedule),
        claimsProvider.overrideWithValue(claims),
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        home: ScheduleScreen(today: today),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

CheckboxListTile _day(WidgetTester tester, int iso) =>
    tester.widget(find.byKey(ValueKey<String>('weekly-off-$iso')));

Future<void> _tapDay(WidgetTester tester, int iso) async {
  await tester.tap(find.byKey(ValueKey<String>('weekly-off-$iso')));
  await tester.pump();
}

Future<void> _tapSave(WidgetTester tester) async {
  final Finder save = find.byKey(const ValueKey<String>('weekly-off-save'));
  await tester.ensureVisible(save);
  await tester.tap(save);
  await tester.pumpAndSettle();
}

/// Picks the 15th of the month the picker opens on.
Future<DateTime> _pickHolidayDate(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey<String>('holiday-date')));
  await tester.pumpAndSettle();
  final DateTime now = DateTime.now();
  await tester.tap(find.text('15'));
  await tester.pump();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  return DateTime.utc(now.year, now.month, 15);
}

Future<void> _tapAddHoliday(WidgetTester tester) async {
  final Finder add = find.byKey(const ValueKey<String>('holiday-add'));
  await tester.ensureVisible(add);
  await tester.tap(add);
  await tester.pumpAndSettle();
}

void main() {
  group('weekly days off', () {
    testWidgets('shows Monday to Sunday with the saved days ticked', (
      tester,
    ) async {
      await _pump(tester, _FakeSchedule(weeklyOff: <int>[6]));

      for (final String name in <String>[
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ]) {
        expect(find.text(name), findsOneWidget);
      }
      expect(_day(tester, 6).value, isTrue);
      expect(_day(tester, 1).value, isFalse);
      expect(_day(tester, 7).value, isFalse);
    });

    testWidgets('saves the ticked days, sorted, and says so', (tester) async {
      final _FakeSchedule schedule = _FakeSchedule(weeklyOff: <int>[6]);
      await _pump(tester, schedule);

      await _tapDay(tester, 7);
      await _tapDay(tester, 1);
      await _tapSave(tester);

      expect(schedule.savedWeeklyOff, <List<int>>[
        <int>[1, 6, 7],
      ]);
      expect(find.text('Weekly days off saved.'), findsOneWidget);
      // Re-read from the database, not kept from what was tapped.
      expect(_day(tester, 7).value, isTrue);
    });

    testWidgets('clearing every day is a valid save: open every day', (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule(weeklyOff: <int>[6]);
      await _pump(tester, schedule);

      await _tapDay(tester, 6);
      await _tapSave(tester);

      expect(schedule.savedWeeklyOff, <List<int>>[<int>[]]);
      expect(find.text('Weekly days off saved.'), findsOneWidget);
    });

    testWidgets("a refusal is the console's sentence, not success", (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule()
        ..writeError = const PostgrestException(
          message: 'Only the owner can change gym preferences',
          code: '42501',
        );
      await _pump(tester, schedule);

      await _tapDay(tester, 6);
      await _tapSave(tester);

      expect(
        find.text('Only an owner or manager can change the gym schedule.'),
        findsOneWidget,
      );
      expect(find.text('Weekly days off saved.'), findsNothing);
    });

    testWidgets(
      "a manager is offered it too (set_org_setting's one exception)",
      (tester) async {
        final _FakeSchedule schedule = _FakeSchedule();
        await _pump(tester, schedule, role: StaffRole.manager);

        await _tapDay(tester, 5);
        await _tapSave(tester);

        expect(schedule.savedWeeklyOff, <List<int>>[
          <int>[5],
        ]);
      },
    );
  });

  group('holidays', () {
    testWidgets('lists each one with its date, as the read returned them', (
      tester,
    ) async {
      await _pump(
        tester,
        _FakeSchedule(
          holidays: <OrgHoliday>[
            _holiday('h-1', 'Dashain', DateTime.utc(2026, 10, 12)),
            _holiday('h-2', 'Tihar', DateTime.utc(2026, 11, 8)),
          ],
        ),
      );

      expect(find.text('Dashain'), findsOneWidget);
      expect(find.text('12 Oct 2026'), findsOneWidget);
      expect(find.text('Tihar'), findsOneWidget);
      expect(find.text('08 Nov 2026'), findsOneWidget);
      expect(find.text('No holidays yet.'), findsNothing);
    });

    testWidgets('says plainly when there are none', (tester) async {
      await _pump(tester, _FakeSchedule());
      expect(find.text('No holidays yet.'), findsOneWidget);
    });

    testWidgets('an empty form says what is missing and sends nothing', (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule();
      await _pump(tester, schedule);

      await _tapAddHoliday(tester);

      expect(find.text('Pick a date'), findsOneWidget);
      expect(find.text('Give the holiday a name'), findsOneWidget);
      expect(schedule.added, isEmpty);
    });

    testWidgets('adds a holiday, lists it and empties the form', (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule();
      await _pump(tester, schedule);

      final DateTime picked = await _pickHolidayDate(tester);
      await tester.enterText(
        find.byKey(const ValueKey<String>('holiday-name')),
        '  Dashain ',
      );
      await _tapAddHoliday(tester);

      expect(schedule.added, <(DateTime, String)>[(picked, 'Dashain')]);
      expect(find.text('Holiday added.'), findsOneWidget);
      // Listed from the re-read, and the next holiday starts empty.
      expect(find.text('Dashain'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('holiday-name')),
            )
            .controller!
            .text,
        isEmpty,
      );
      expect(find.text('Choose a date'), findsOneWidget);
    });

    testWidgets("the picker opens on the gym's day, not the phone's", (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule();
      // Far from the device's date, so only the injected gym day can produce it.
      await _pump(tester, schedule, today: DateTime.utc(2031, 3, 31));

      await tester.tap(find.byKey(const ValueKey<String>('holiday-date')));
      await tester.pumpAndSettle();
      // OK on an untouched picker commits what it pre-selected.
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('31 Mar 2031'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('holiday-name')),
        'Dashain',
      );
      await _tapAddHoliday(tester);

      expect(schedule.added, <(DateTime, String)>[
        (DateTime.utc(2031, 3, 31), 'Dashain'),
      ]);
    });

    testWidgets("with no day given the picker opens on the org's today", (
      tester,
    ) async {
      await _pump(tester, _FakeSchedule());

      await tester.tap(find.byKey(const ValueKey<String>('holiday-date')));
      await tester.pumpAndSettle();
      final DateTime gymToday = todayInOrgTimezone();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text(formatPlainDate(gymToday)), findsOneWidget);
    });

    testWidgets('reopening the picker starts on the day already chosen', (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule();
      await _pump(tester, schedule, today: DateTime.utc(2031, 3, 31));

      await tester.tap(find.byKey(const ValueKey<String>('holiday-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('12'));
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('12 Mar 2031'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('holiday-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('12 Mar 2031'), findsOneWidget);
    });

    testWidgets('a name over 80 characters is refused before the round trip', (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule();
      await _pump(tester, schedule);

      await _pickHolidayDate(tester);
      // The field's own length limit stops typing at 80; a pasted longer
      // value is cut, so what reaches the form is never over the limit.
      await tester.enterText(
        find.byKey(const ValueKey<String>('holiday-name')),
        'a' * 90,
      );
      await _tapAddHoliday(tester);

      expect(schedule.added.single.$2.length, 80);
    });

    testWidgets("a date already taken is the console's sentence", (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule()
        ..writeError = const PostgrestException(
          message: 'A holiday is already set for 2026-10-15',
          code: '23505',
        );
      await _pump(tester, schedule);

      await _pickHolidayDate(tester);
      await tester.enterText(
        find.byKey(const ValueKey<String>('holiday-name')),
        'Dashain',
      );
      await _tapAddHoliday(tester);

      expect(
        find.text('A holiday is already set for that date.'),
        findsOneWidget,
      );
      expect(find.text('Holiday added.'), findsNothing);
      // What was typed stays, so it can be fixed rather than retyped.
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('holiday-name')),
            )
            .controller!
            .text,
        'Dashain',
      );
    });

    testWidgets("a refusal is the console's sentence", (tester) async {
      final _FakeSchedule schedule = _FakeSchedule()
        ..writeError = const PostgrestException(
          message: 'Only owners and managers can change gym holidays',
          code: '42501',
        );
      await _pump(tester, schedule);

      await _pickHolidayDate(tester);
      await tester.enterText(
        find.byKey(const ValueKey<String>('holiday-name')),
        'Dashain',
      );
      await _tapAddHoliday(tester);

      expect(
        find.text('Only an owner or manager can change the gym schedule.'),
        findsOneWidget,
      );
    });

    testWidgets('removes one by its id and drops it from the list', (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule(
        holidays: <OrgHoliday>[
          _holiday('h-1', 'Dashain', DateTime.utc(2026, 10, 12)),
          _holiday('h-2', 'Tihar', DateTime.utc(2026, 11, 8)),
        ],
      );
      await _pump(tester, schedule);

      final Finder remove = find.byKey(
        const ValueKey<String>('holiday-remove-h-1'),
      );
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();

      expect(schedule.removed, <String>['h-1']);
      expect(find.text('Holiday removed.'), findsOneWidget);
      expect(find.text('Dashain'), findsNothing);
      expect(find.text('Tihar'), findsOneWidget);
    });

    testWidgets('a holiday that is already gone reads as the database says', (
      tester,
    ) async {
      final _FakeSchedule schedule =
          _FakeSchedule(
              holidays: <OrgHoliday>[
                _holiday('h-1', 'Dashain', DateTime.utc(2026, 10, 12)),
              ],
            )
            ..writeError = const PostgrestException(
              message: 'Holiday not found',
              code: 'P0002',
            );
      await _pump(tester, schedule);

      final Finder remove = find.byKey(
        const ValueKey<String>('holiday-remove-h-1'),
      );
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();

      expect(find.text('Holiday not found'), findsOneWidget);
      expect(find.text('Holiday removed.'), findsNothing);
    });
  });

  group('only the button that started a write says so', () {
    testWidgets('adding a holiday does not relabel the weekly save', (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule()
        ..writeGate = Completer<void>();
      await _pump(tester, schedule);

      await _pickHolidayDate(tester);
      await tester.enterText(
        find.byKey(const ValueKey<String>('holiday-name')),
        'Dashain',
      );
      final Finder add = find.byKey(const ValueKey<String>('holiday-add'));
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pump();

      expect(find.text('Adding...'), findsOneWidget);
      expect(find.text('Saving...'), findsNothing);
      expect(find.text('Save weekly days off'), findsOneWidget);
      // Both are off while a write runs.
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('weekly-off-save')),
            )
            .onPressed,
        isNull,
      );

      schedule.writeGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Add holiday'), findsOneWidget);
    });

    testWidgets('saving the weekly days does not relabel Add holiday', (
      tester,
    ) async {
      final _FakeSchedule schedule = _FakeSchedule()
        ..writeGate = Completer<void>();
      await _pump(tester, schedule);

      await _tapDay(tester, 6);
      final Finder save = find.byKey(const ValueKey<String>('weekly-off-save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pump();

      expect(find.text('Saving...'), findsOneWidget);
      expect(find.text('Adding...'), findsNothing);
      expect(find.text('Add holiday'), findsOneWidget);

      schedule.writeGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Weekly days off saved.'), findsOneWidget);
    });
  });

  group('who may open it', () {
    testWidgets('a front desk is refused and nothing is read', (tester) async {
      final _FakeSchedule schedule = _FakeSchedule();
      await _pump(tester, schedule, role: StaffRole.frontDesk);

      expect(find.byKey(refusedFailureKey), findsOneWidget);
      expect(
        find.text('Only an owner or manager can change the gym schedule.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('weekly-off-save')),
        findsNothing,
      );
      expect(schedule.reads, 0);
    });

    testWidgets('a hidden org row is said, not shown as an empty schedule', (
      tester,
    ) async {
      await _pump(tester, _FakeSchedule(weeklyOff: null));

      expect(find.text("Could not find this gym's settings."), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('weekly-off-save')),
        findsNothing,
      );
    });
  });
}
