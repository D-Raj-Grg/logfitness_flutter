// What the "Add holiday" form will and will not send, decided without a
// widget. Mirrors `holidaySchema` in
// `logfitness_saas/app/(app)/settings/schedule/actions.ts`, sentences included;
// `add_org_holiday` (migration `20261109130000_gym_schedule_and_calendar.sql`)
// is the second layer behind it.

/// `org_holidays_name_check`: 1 to 80 characters once trimmed.
const int kMaxHolidayNameLength = 80;

/// The earliest and latest date `add_org_holiday` accepts.
final DateTime kEarliestHoliday = DateTime.utc(2000, 1, 1);
final DateTime kLatestHoliday = DateTime.utc(2100, 12, 31);

enum HolidayField { date, name }

class HolidayValidation {
  const HolidayValidation({required this.errors, this.onDate, this.name});

  final Map<HolidayField, String> errors;

  /// The cleaned values, present only when [isValid].
  final DateTime? onDate;
  final String? name;

  bool get isValid => errors.isEmpty && onDate != null && name != null;
}

HolidayValidation validateHoliday({
  required DateTime? onDate,
  required String name,
}) {
  final Map<HolidayField, String> errors = <HolidayField, String>{};

  if (onDate == null) {
    errors[HolidayField.date] = 'Pick a date';
  }

  final String trimmed = name.trim();
  if (trimmed.isEmpty) {
    errors[HolidayField.name] = 'Give the holiday a name';
  } else if (trimmed.length > kMaxHolidayNameLength) {
    errors[HolidayField.name] = 'Keep it to $kMaxHolidayNameLength characters';
  }

  if (errors.isNotEmpty) return HolidayValidation(errors: errors);
  return HolidayValidation(errors: errors, onDate: onDate, name: trimmed);
}
