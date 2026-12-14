// What the "Add holiday" form will and will not send. Parity target: the
// `holidaySchema` in `logfitness_saas/app/(app)/settings/schedule/actions.ts`,
// word for word.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/validation/holiday_form.dart';

void main() {
  test('a date and a name are accepted, and the name is trimmed', () {
    final HolidayValidation result = validateHoliday(
      onDate: DateTime.utc(2026, 10, 12),
      name: '  Dashain  ',
    );

    expect(result.isValid, isTrue);
    expect(result.name, 'Dashain');
    expect(result.onDate, DateTime.utc(2026, 10, 12));
  });

  test('no date is "Pick a date"', () {
    final HolidayValidation result = validateHoliday(
      onDate: null,
      name: 'Dashain',
    );

    expect(result.isValid, isFalse);
    expect(result.errors[HolidayField.date], 'Pick a date');
    expect(result.errors.containsKey(HolidayField.name), isFalse);
  });

  test('a blank name is "Give the holiday a name"', () {
    for (final String blank in <String>['', '   ']) {
      final HolidayValidation result = validateHoliday(
        onDate: DateTime.utc(2026, 10, 12),
        name: blank,
      );
      expect(result.errors[HolidayField.name], 'Give the holiday a name');
    }
  });

  test('eighty characters is the limit', () {
    final String eighty = 'a' * 80;
    expect(
      validateHoliday(onDate: DateTime.utc(2026, 10, 12), name: eighty).isValid,
      isTrue,
    );
    expect(
      validateHoliday(
        onDate: DateTime.utc(2026, 10, 12),
        name: '${eighty}a',
      ).errors[HolidayField.name],
      'Keep it to 80 characters',
    );
  });

  test('both problems are reported together', () {
    final HolidayValidation result = validateHoliday(onDate: null, name: '');
    expect(result.errors.keys, containsAll(HolidayField.values));
  });
}
