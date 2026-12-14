// Visit requests booked in the members' app: the rules that are not a screen.
//
// Parity target: `logfitness_saas/lib/visitor-booking.ts` and the matching half
// of `listAppBookingHints` in `lib/db/visitors.ts`. Backend:
// `20261207100000_visit_requests.sql` .. `20261207100300_...no_manual_sms.sql`.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/visitors/visitor.dart';
import 'package:logfitness_flutter/data/visitors/visitor_booking.dart';
import 'package:logfitness_flutter/data/visitors/visitors_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Visitor _visitor({
  String id = 'v-1',
  String phone = '9812345678',
  String source = kVisitorSourceApp,
  DateTime? arrivedAt,
  VisitorStatus status = VisitorStatus.isNew,
  DateTime? visitedOn,
  DateTime? createdAt,
}) =>
    Visitor(
      id: id,
      orgId: 'org-1',
      branchId: 'branch-1',
      kind: VisitorKind.enquiry,
      fullName: 'Anjali Shrestha',
      phone: phone,
      visitedOn: visitedOn ?? DateTime.utc(2026, 12, 12),
      status: status,
      source: source,
      arrivedAt: arrivedAt,
      createdAt: createdAt ?? DateTime.utc(2026, 12, 10, 4),
      updatedAt: DateTime.utc(2026, 12, 10, 4),
    );

void main() {
  group('Visitor model', () {
    Map<String, dynamic> row({Map<String, dynamic> extra = const {}}) => {
          'id': 'v-1',
          'org_id': 'org-1',
          'branch_id': 'branch-1',
          'kind': 'enquiry',
          'full_name': 'Anjali Shrestha',
          'phone': '9812345678',
          'visited_on': '2026-12-12',
          'status': 'new',
          'created_at': '2026-12-10T04:00:00+00:00',
          'updated_at': '2026-12-10T04:00:00+00:00',
          ...extra,
        };

    test('reads source and arrived_at off an app booking', () {
      final visitor = Visitor.fromJson(
        row(extra: {'source': 'app', 'arrived_at': '2026-12-12T05:30:00+00:00'}),
      );

      expect(visitor.source, 'app');
      expect(visitor.arrivedAt, DateTime.parse('2026-12-12T05:30:00+00:00'));
      expect(visitor.isAppBooking, isTrue);
    });

    test('a row without them is a desk visitor, as the column default says', () {
      final visitor = Visitor.fromJson(row());

      expect(visitor.source, kVisitorSourceDesk);
      expect(visitor.arrivedAt, isNull);
      expect(visitor.isAppBooking, isFalse);
      expect(visitor.isPendingAppBooking, isFalse);
    });

    test('a source this build has never heard of still renders', () {
      final visitor = Visitor.fromJson(row(extra: {'source': 'kiosk'}));

      expect(visitor.isAppBooking, isFalse);
      expect(visitor.isPendingAppBooking, isFalse);
    });

    test('pending is an app booking nobody has marked arrived', () {
      expect(_visitor().isPendingAppBooking, isTrue);
      expect(
        _visitor(status: VisitorStatus.contacted).isPendingAppBooking,
        isTrue,
      );
    });

    test('arrived, converted and desk rows are not pending', () {
      expect(
        _visitor(arrivedAt: DateTime.utc(2026, 12, 12)).isPendingAppBooking,
        isFalse,
      );
      // A booking that became a member is a member's record now.
      expect(
        _visitor(status: VisitorStatus.converted).isPendingAppBooking,
        isFalse,
      );
      expect(_visitor(source: kVisitorSourceDesk).isPendingAppBooking, isFalse);
    });
  });

  group('visitDateLabel', () {
    final today = DateTime.utc(2026, 12, 12);

    test('a booking for today or later wants to visit', () {
      expect(
        visitDateLabel(_visitor(visitedOn: DateTime.utc(2026, 12, 12)), today),
        'Wants to visit',
      );
      expect(
        visitDateLabel(_visitor(visitedOn: DateTime.utc(2026, 12, 20)), today),
        'Wants to visit',
      );
    });

    test('a booking whose day has passed without them arriving wanted to', () {
      expect(
        visitDateLabel(_visitor(visitedOn: DateTime.utc(2026, 12, 11)), today),
        'Wanted to visit',
      );
    });

    test('a walk-in, or someone marked arrived, simply visited', () {
      expect(
        visitDateLabel(_visitor(source: kVisitorSourceDesk), today),
        'Visited',
      );
      expect(
        visitDateLabel(
          _visitor(arrivedAt: DateTime.utc(2026, 12, 12, 5)),
          today,
        ),
        'Visited',
      );
    });
  });

  test('looseMsisdnPattern puts anything between the digits', () {
    expect(looseMsisdnPattern('9812345678'), '%9%8%1%2%3%4%5%6%7%8%');
  });

  group('appBookingHints', () {
    HintVisitorRow other({
      String id = 'v-0',
      String phone = '9812345678',
      DateTime? createdAt,
      String source = kVisitorSourceDesk,
      DateTime? arrivedAt,
    }) =>
        (
          id: id,
          phone: phone,
          createdAt: createdAt ?? DateTime.utc(2026, 12, 1),
          source: source,
          arrivedAt: arrivedAt,
        );

    test('names the member whose number it is, in any spelling', () {
      final hints = appBookingHints(
        rows: <Visitor>[_visitor(phone: '98123 45678')],
        members: <HintMemberRow>[
          (id: 'm-94', memberCode: 'M00094', phone: '+977 9812345678'),
        ],
        others: const <HintVisitorRow>[],
      );

      expect(hints['v-1']!.member!.memberCode, 'M00094');
      expect(hints['v-1']!.member!.id, 'm-94');
      expect(hints['v-1']!.visitedBefore, isFalse);
    });

    test('no member, no match', () {
      final hints = appBookingHints(
        rows: <Visitor>[_visitor()],
        members: <HintMemberRow>[
          (id: 'm-1', memberCode: 'M00001', phone: '9800000000'),
        ],
        others: const <HintVisitorRow>[],
      );

      expect(hints['v-1']!.member, isNull);
    });

    test('a desk visitor logged earlier is a visit', () {
      final hints = appBookingHints(
        rows: <Visitor>[_visitor()],
        members: const <HintMemberRow>[],
        others: <HintVisitorRow>[other(phone: '981-234-5678')],
      );

      expect(hints['v-1']!.visitedBefore, isTrue);
    });

    test('an earlier app booking counts only if it was marked arrived', () {
      final arrived = appBookingHints(
        rows: <Visitor>[_visitor()],
        members: const <HintMemberRow>[],
        others: <HintVisitorRow>[
          other(
            source: kVisitorSourceApp,
            arrivedAt: DateTime.utc(2026, 12, 2),
          ),
        ],
      );
      final noShow = appBookingHints(
        rows: <Visitor>[_visitor()],
        members: const <HintMemberRow>[],
        others: <HintVisitorRow>[other(source: kVisitorSourceApp)],
      );

      expect(arrived['v-1']!.visitedBefore, isTrue);
      // A booking nobody turned up for is not a visit.
      expect(noShow['v-1']!.visitedBefore, isFalse);
    });

    test('never itself, never anything created after it', () {
      final hints = appBookingHints(
        rows: <Visitor>[_visitor()],
        members: const <HintMemberRow>[],
        others: <HintVisitorRow>[
          other(id: 'v-1', createdAt: DateTime.utc(2026, 12, 1)),
          other(id: 'v-2', createdAt: DateTime.utc(2026, 12, 11)),
          other(id: 'v-3', phone: '9800000000'),
        ],
      );

      expect(hints['v-1']!.visitedBefore, isFalse);
    });

    test('only app bookings get an entry', () {
      final hints = appBookingHints(
        rows: <Visitor>[
          _visitor(id: 'desk', source: kVisitorSourceDesk),
          _visitor(id: 'app'),
          _visitor(id: 'odd', phone: 'not a number'),
        ],
        members: <HintMemberRow>[
          (id: 'm-94', memberCode: 'M00094', phone: '9812345678'),
        ],
        others: const <HintVisitorRow>[],
      );

      expect(hints.keys, <String>['app']);
    });
  });

  group('visitorSortKeys', () {
    test('a chosen sort wins over the source, and still ends on id', () {
      for (final sort in <VisitorSort>[VisitorSort.oldest, VisitorSort.name]) {
        final keys = visitorSortKeys(source: kVisitorSourceApp, sort: sort);
        expect(keys.last.column, 'id');
        expect(keys.first.ascending, isTrue);
      }
    });

    test('the log is newest visit first', () {
      expect(
        visitorSortKeys(source: null).map((k) => '${k.column} ${k.ascending}'),
        <String>['visited_on false', 'created_at false', 'id false'],
      );
    });

    test('app bookings: waiting first, soonest day first, then who arrived', () {
      final keys = visitorSortKeys(source: kVisitorSourceApp);

      // Nulls lead a descending sort, and an un-arrived booking has a null
      // arrived_at: the people still to come head the list.
      expect(keys.first.column, 'arrived_at');
      expect(keys.first.ascending, isFalse);
      expect(keys.first.nullsFirst, isTrue);
      expect(
        keys.skip(1).map((k) => '${k.column} ${k.ascending}'),
        <String>['visited_on true', 'created_at true', 'id true'],
      );
    });

    test('both end on id, so paging cannot drop or repeat a row', () {
      expect(visitorSortKeys(source: null).last.column, 'id');
      expect(visitorSortKeys(source: kVisitorSourceApp).last.column, 'id');
    });
  });

  group('markVisitorArrivedFailure', () {
    // The three sentences `mark_visitor_arrived` refuses with. The console
    // shows the database's own message for every one of them; so does the app.
    test('a visit not booked in the app: verbatim', () {
      final failure = markVisitorArrivedFailure(
        const PostgrestException(
          message: 'Only a visit booked in the app can be marked arrived',
          code: '23514',
        ),
      );

      expect(
        failure.message,
        'Only a visit booked in the app can be marked arrived',
      );
    });

    test('a double tap from two desks: verbatim', () {
      final failure = markVisitorArrivedFailure(
        const PostgrestException(
          message: 'That visitor has already been marked arrived',
          code: '23514',
        ),
      );

      expect(failure.message, 'That visitor has already been marked arrived');
      expect(failure.kind, FailureKind.invalid);
    });

    test('another branch: the sentence, still a refusal', () {
      final failure = markVisitorArrivedFailure(
        const PostgrestException(
          message: 'You cannot change a visitor logged at another branch',
          code: '42501',
        ),
      );

      // mapError alone would replace this with its one generic refusal.
      expect(
        failure.message,
        'You cannot change a visitor logged at another branch',
      );
      expect(failure.isRefusal, isTrue);
      expect(failure.code, '42501');
    });

    test('a role the RPC refuses: its sentence too', () {
      final failure = markVisitorArrivedFailure(
        const PostgrestException(
          message: 'Only an owner, manager or front desk can mark a visitor '
              'arrived',
          code: '42501',
        ),
      );

      expect(failure.isRefusal, isTrue);
      expect(failure.message, contains('Only an owner, manager or front desk'));
    });

    test('anything else goes through the shared mapper', () {
      final failure = markVisitorArrivedFailure(
        const PostgrestException(message: 'Visitor not found', code: 'P0002'),
      );

      expect(failure.kind, FailureKind.notFound);
      expect(failure.message, 'Visitor not found');
      expect(
        markVisitorArrivedFailure(StateError('boom')).kind,
        FailureKind.unknown,
      );
    });
  });
}
