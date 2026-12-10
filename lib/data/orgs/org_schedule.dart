// The gym's closed days, as the app holds them.
//
// Mirrors `logfitness_saas/lib/schedule.ts`: the weekdays a gym can close on,
// the defensive read of `orgs.settings.weekly_off`, and one `org_holidays` row.
// Both are org-level (every branch), and the members' attendance calendar reads
// them to show "off" instead of "absent".
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/format/plain_date.dart';

part 'org_schedule.freezed.dart';
part 'org_schedule.g.dart';

/// One day of the week, under the ISO number the database stores it as.
@immutable
class Weekday {
  const Weekday(this.iso, this.label);

  /// 1 (Monday) to 7 (Sunday).
  final int iso;
  final String label;
}

/// Monday to Sunday, in the console's order (`WEEKDAYS` upstream).
const List<Weekday> kWeekdays = <Weekday>[
  Weekday(1, 'Monday'),
  Weekday(2, 'Tuesday'),
  Weekday(3, 'Wednesday'),
  Weekday(4, 'Thursday'),
  Weekday(5, 'Friday'),
  Weekday(6, 'Saturday'),
  Weekday(7, 'Sunday'),
];

/// Reads `orgs.settings.weekly_off` defensively: anything odd means "no weekly
/// off". Sorted and deduplicated, which is how `set_org_setting` stores it.
List<int> readWeeklyOff(Object? settings) {
  if (settings is! Map) return const <int>[];
  final Object? raw = settings['weekly_off'];
  if (raw is! List) return const <int>[];

  final Set<int> days = <int>{};
  for (final Object? entry in raw) {
    // A bool is not a number here, and a fraction is not a weekday.
    if (entry is num && entry % 1 == 0) {
      final int day = entry.toInt();
      if (day >= 1 && day <= 7) days.add(day);
    }
  }
  return days.toList()..sort();
}

/// One date the whole gym is closed (`public.org_holidays`).
@freezed
abstract class OrgHoliday with _$OrgHoliday {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory OrgHoliday({
    required String id,
    @PlainDateConverter() required DateTime onDate,
    required String name,
  }) = _OrgHoliday;

  factory OrgHoliday.fromJson(Map<String, dynamic> json) =>
      _$OrgHolidayFromJson(json);
}
