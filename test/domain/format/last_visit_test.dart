// "Last visit" in words a desk can read at a glance -- the Dart side of the
// console's `lib/last-visit.ts`, with the same four answers.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/format/last_visit.dart';

void main() {
  final DateTime today = DateTime.utc(2026, 12, 10);

  test('a member who has never been in says Never', () {
    final LastVisit visit = lastVisitLabel(null, today);
    expect(visit.label, 'Never');
    expect(visit.short, 'Never seen');
    expect(visit.never, isTrue);
  });

  test('today, yesterday, and a count of days after that', () {
    expect(lastVisitLabel(DateTime.utc(2026, 12, 10), today).label, 'Today');
    expect(lastVisitLabel(DateTime.utc(2026, 12, 9), today).label, 'Yesterday');
    expect(
      lastVisitLabel(DateTime.utc(2026, 12, 8), today).label,
      '2 days ago',
    );
    expect(
      lastVisitLabel(DateTime.utc(2026, 11, 10), today).label,
      '30 days ago',
    );
    expect(lastVisitLabel(DateTime.utc(2026, 12, 8), today).never, isFalse);
    expect(lastVisitLabel(DateTime.utc(2026, 11, 10), today).short, '30d ago');
  });

  test('a visit dated after our today still reads as today', () {
    // The org's clock can be ahead of the one `today` came from by an
    // evening; a negative age must not render as "-1 days ago".
    expect(lastVisitLabel(DateTime.utc(2026, 12, 11), today).label, 'Today');
  });
}
