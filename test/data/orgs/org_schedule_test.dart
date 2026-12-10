// The gym's closed days: what comes off `orgs.settings`, what a holiday row
// decodes to, and exactly what is sent to the two RPCs and to
// `set_org_setting`. Parity target: `logfitness_saas/lib/schedule.ts` and
// `lib/db/org-schedule.ts`.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/orgs/org_schedule.dart';
import 'package:logfitness_flutter/data/orgs/org_schedule_repository.dart';

void main() {
  group('readWeeklyOff', () {
    test('reads the saved weekdays', () {
      expect(
        readWeeklyOff(<String, dynamic>{
          'weekly_off': <dynamic>[6],
        }),
        <int>[6],
      );
    });

    test('sorts and drops repeats, as the database stores it', () {
      expect(
        readWeeklyOff(<String, dynamic>{
          'weekly_off': <dynamic>[7, 1, 7, 6, 1],
        }),
        <int>[1, 6, 7],
      );
    });

    test('anything odd means no weekly off, never an error', () {
      expect(readWeeklyOff(null), isEmpty);
      expect(readWeeklyOff('closed on Saturdays'), isEmpty);
      expect(readWeeklyOff(<dynamic>[6]), isEmpty);
      expect(readWeeklyOff(<String, dynamic>{}), isEmpty);
      expect(readWeeklyOff(<String, dynamic>{'weekly_off': 6}), isEmpty);
      expect(readWeeklyOff(<String, dynamic>{'weekly_off': null}), isEmpty);
    });

    test('keeps only whole numbers from 1 (Monday) to 7 (Sunday)', () {
      expect(
        readWeeklyOff(<String, dynamic>{
          'weekly_off': <dynamic>[0, 8, 3, '4', null, 2.5, 5.0, -1, true],
        }),
        <int>[3, 5],
      );
    });
  });

  group('kWeekdays', () {
    test('is Monday to Sunday under their ISO numbers', () {
      expect(
        kWeekdays.map((Weekday day) => (day.iso, day.label)).toList(),
        <(int, String)>[
          (1, 'Monday'),
          (2, 'Tuesday'),
          (3, 'Wednesday'),
          (4, 'Thursday'),
          (5, 'Friday'),
          (6, 'Saturday'),
          (7, 'Sunday'),
        ],
      );
    });
  });

  group('OrgHoliday', () {
    test('decodes a row, the date as a calendar day', () {
      final OrgHoliday holiday = OrgHoliday.fromJson(<String, dynamic>{
        'id': 'h-1',
        'on_date': '2026-10-12',
        'name': 'Dashain',
      });

      expect(holiday.id, 'h-1');
      expect(holiday.name, 'Dashain');
      // UTC midnight: no offset may move the day (plain_date.dart).
      expect(holiday.onDate, DateTime.utc(2026, 10, 12));
    });
  });

  group('what is sent', () {
    test(
      'add_org_holiday takes p_on_date as a plain date and a trimmed p_name',
      () {
        expect(
          addOrgHolidayParams(DateTime.utc(2026, 10, 12), '  Dashain '),
          <String, dynamic>{'p_on_date': '2026-10-12', 'p_name': 'Dashain'},
        );
      },
    );

    test('a date picked on a phone does not drift a day', () {
      // A local midnight east of UTC is still the day before in UTC.
      expect(
        addOrgHolidayParams(DateTime(2026, 10, 12), 'Dashain')['p_on_date'],
        '2026-10-12',
      );
    });

    test('remove_org_holiday takes p_id', () {
      expect(removeOrgHolidayParams('h-1'), <String, dynamic>{'p_id': 'h-1'});
    });

    test(
      'weekly_off goes through set_org_setting as a sorted, deduped list',
      () {
        expect(weeklyOffSettingParams(<int>[7, 6, 6]), <String, dynamic>{
          '_key': 'weekly_off',
          '_value': <int>[6, 7],
        });
        // Clearing every box is a real answer: the gym is open every day.
        expect(weeklyOffSettingParams(<int>[]), <String, dynamic>{
          '_key': 'weekly_off',
          '_value': <int>[],
        });
      },
    );
  });
}
