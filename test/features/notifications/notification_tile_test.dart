// One row of the delivery log, checked where it can silently drift.
//
// The question a row answers is "was this person told, and if not why not", so
// the recipient, the body and the failure text are the three things that must
// never go missing. The two conditional lines -- the attempt count and the
// sender's name -- are asserted in both directions, because a line that
// appears when it should not is as wrong as one that does not appear at all:
// "1 attempts" is noise, and "by" nobody is a lie about who pressed Send.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/notification_message.dart';
import 'package:logfitness_flutter/features/notifications/widgets/notification_status_badge.dart';
import 'package:logfitness_flutter/features/notifications/widgets/notification_tile.dart';

NotificationMessage _message({
  String status = 'sent',
  int attempts = 1,
  String? lastError,
  String? createdBy,
  String body = 'Your membership at Log Fitness ends on 14 Sep.',
  String? provider = 'sparrow_sms',
  String? route,
  String? deviceId,
  int simAttempts = 0,
  String? deliveryStatus,
  String? deliveredAt,
}) => NotificationMessage.fromJson(<String, dynamic>{
  'id': 'm-1',
  'org_id': 'org-1',
  'branch_id': 'branch-1',
  'member_id': 'member-1',
  'channel': 'sms',
  'event': 'renewal_reminder',
  'provider': provider,
  'route': route,
  'device_id': deviceId,
  'sim_attempts': simAttempts,
  'delivery_status': deliveryStatus,
  'delivered_at': deliveredAt,
  'to_address': '9779800000000',
  'body': body,
  'status': status,
  'attempts': attempts,
  'scheduled_for': '2026-09-11T02:30:00+00:00',
  'next_attempt_at': '2026-09-11T02:30:00+00:00',
  'last_error': lastError,
  'dedupe_key': 'renewal_reminder:member-1:2026-09-14',
  'created_by': createdBy,
  'created_at': '2026-09-11T02:30:00+00:00',
  'updated_at': '2026-09-11T02:30:04+00:00',
});

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('NotificationTile', () {
    testWidgets('leads with the recipient and shows what was said', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrap(NotificationTile(message: _message())));

      expect(find.text('9779800000000'), findsOneWidget);
      // The body is the record of what the member was actually told -- it is
      // stored at enqueue time for exactly that reason, so the row shows it
      // rather than re-rendering the template.
      expect(
        find.text('Your membership at Log Fitness ends on 14 Sep.'),
        findsOneWidget,
      );
    });

    testWidgets('carries the reason, the channel and the time', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrap(NotificationTile(message: _message())));

      expect(find.textContaining('Renewal'), findsOneWidget);
      // 'SMS · Renewal', not a bare 'SMS': the gateway's own name ("Sparrow
      // SMS") now sits on the Via line and would match too.
      expect(find.textContaining('SMS · Renewal'), findsOneWidget);
      // 02:30 UTC is 08:15 on the org's wall clock (+05:45), not the device's.
      expect(find.textContaining('08:15'), findsOneWidget);
    });

    testWidgets('shows the status badge', (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(NotificationTile(message: _message(status: 'skipped'))),
      );

      expect(find.byType(NotificationStatusBadge), findsOneWidget);
      expect(find.text('Not sent'), findsOneWidget);
    });
  });

  group('the failure text', () {
    testWidgets('is rendered in full when there is one', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(
              status: 'failed',
              lastError: 'Gateway returned 401: invalid token',
            ),
          ),
        ),
      );

      // Not truncated and not hidden behind a tap: it is the reason the log
      // is being read.
      expect(find.text('Gateway returned 401: invalid token'), findsOneWidget);
    });

    testWidgets('a skipped row explains itself too', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(
              status: 'skipped',
              lastError: 'No active sms gateway',
            ),
          ),
        ),
      );

      expect(find.text('No active sms gateway'), findsOneWidget);
    });

    testWidgets('nothing is rendered when the row has no error', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrap(NotificationTile(message: _message())));

      expect(find.textContaining('Gateway returned'), findsNothing);
    });
  });

  group('the attempt count', () {
    testWidgets('appears once a row has been retried', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(message: _message(status: 'failed', attempts: 3)),
        ),
      );

      expect(find.textContaining('3 attempts'), findsOneWidget);
    });

    testWidgets('stays hidden at one attempt -- "1 attempts" is noise', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(NotificationTile(message: _message(attempts: 1))),
      );

      expect(find.textContaining('attempt'), findsNothing);
    });

    testWidgets('stays hidden on a row nothing has tried yet', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(message: _message(status: 'queued', attempts: 0)),
        ),
      );

      expect(find.textContaining('attempt'), findsNothing);
    });
  });

  group('who pressed Send', () {
    testWidgets('is named when the caller resolved one', (
      WidgetTester tester,
    ) async {
      // The log holds `created_by`, an id; the name is resolved by the caller
      // and passed in, which is why it is a parameter rather than a lookup.
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(createdBy: 'staff-1'),
            senderName: 'Ramesh',
          ),
        ),
      );

      expect(find.textContaining('by Ramesh'), findsOneWidget);
    });

    testWidgets('is absent on a row a sweep raised', (
      WidgetTester tester,
    ) async {
      // Null `created_by`, so no name to pass. Inventing a "by" line here
      // would attribute a 02:30 sweep to whoever happens to be reading.
      await tester.pumpWidget(_wrap(NotificationTile(message: _message())));

      expect(find.textContaining(' by '), findsNothing);
    });

    testWidgets('is absent when the caller could not resolve the name', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(NotificationTile(message: _message(createdBy: 'staff-1'))),
      );

      expect(find.textContaining(' by '), findsNothing);
    });
  });

  group('Via', () {
    testWidgets('a SIM row says so, names the reader and counts the tries', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(
              provider: 'device_sim',
              route: 'sim',
              deviceId: 'device-1',
              simAttempts: 3,
            ),
            deviceName: 'Front gate',
          ),
        ),
      );

      expect(find.text('Via SIM'), findsOneWidget);
      expect(find.text('Front gate · 3 SIM tries'), findsOneWidget);
      // The paid gateway's name has no business on a row the SIM carried.
      expect(find.textContaining('Sparrow'), findsNothing);
    });

    testWidgets('one SIM try is not worth saying, and the reader is optional', (
      WidgetTester tester,
    ) async {
      // Same rule as "1 attempts": a count that is always there is noise. And
      // a reader the viewer cannot read has no name to give -- the chip stands
      // alone rather than inventing one.
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(
              provider: 'device_sim',
              route: 'sim',
              deviceId: 'device-9',
              simAttempts: 1,
            ),
          ),
        ),
      );

      expect(find.text('Via SIM'), findsOneWidget);
      expect(find.textContaining('SIM tries'), findsNothing);
    });

    testWidgets('the route alone marks a SIM row, as does the provider alone', (
      WidgetTester tester,
    ) async {
      // A claimed row carries both; one from before `route` existed has only
      // the provider, and a row the SIM has claimed but not yet sent has only
      // the route. Both are the SIM's.
      for (final NotificationMessage message in <NotificationMessage>[
        _message(provider: 'device_sim'),
        _message(provider: null, route: 'sim', status: 'queued'),
      ]) {
        await tester.pumpWidget(_wrap(NotificationTile(message: message)));
        expect(find.text('Via SIM'), findsOneWidget);
      }
    });

    testWidgets('a gateway row names the gateway, not the SIM', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(NotificationTile(message: _message(route: 'gateway'))),
      );

      expect(find.text('Via Sparrow SMS'), findsOneWidget);
      expect(find.text('Via SIM'), findsNothing);
    });

    testWidgets('a row nothing has claimed yet has no Via line at all', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(status: 'queued', provider: null, attempts: 0),
          ),
        ),
      );

      expect(find.textContaining('Via'), findsNothing);
    });
  });

  group('delivery ticks', () {
    testWidgets('a delivered SIM message gets two ticks and the console word', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(
              provider: 'device_sim',
              route: 'sim',
              deliveryStatus: 'delivered',
              deliveredAt: '2026-09-11T02:30:19+00:00',
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.done_all_rounded), findsOneWidget);
      expect(find.byIcon(Icons.done_rounded), findsNothing);
      // The status badge says "Delivered" too -- that is the console's wording
      // for `sent`, "delivered to the gateway" -- so the report is the *second*
      // one.
      expect(find.text('Delivered'), findsNWidgets(2));
      // On hover/long press, when the network said so.
      expect(find.byTooltip('Delivered 11 Sep 2026, 08:15'), findsOneWidget);
    });

    testWidgets('a sent message awaiting its report gets one tick', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(
              provider: 'device_sim',
              route: 'sim',
              deliveryStatus: 'pending',
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.done_rounded), findsOneWidget);
      expect(find.byIcon(Icons.done_all_rounded), findsNothing);
      expect(find.text('Not delivered'), findsNothing);
    });

    testWidgets('a message the network could not deliver says so, in red', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(
              provider: 'device_sim',
              route: 'sim',
              deliveryStatus: 'failed',
            ),
          ),
        ),
      );

      expect(find.text('Not delivered'), findsOneWidget);
      expect(find.byIcon(Icons.done_all_rounded), findsNothing);
      expect(find.byIcon(Icons.done_rounded), findsNothing);
    });

    testWidgets('no report asked for, no ticks -- a gateway row has none', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrap(NotificationTile(message: _message())));

      expect(find.byIcon(Icons.done_all_rounded), findsNothing);
      expect(find.byIcon(Icons.done_rounded), findsNothing);
      expect(find.text('Not delivered'), findsNothing);
    });

    testWidgets('a stale report on a row going out again is not ticked', (
      WidgetTester tester,
    ) async {
      // "Send again" puts the row back in the queue; the report belongs to the
      // send before it.
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(
              status: 'queued',
              provider: 'device_sim',
              route: 'sim',
              deliveryStatus: 'delivered',
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.done_all_rounded), findsNothing);
    });
  });

  group('the row as a surface', () {
    testWidgets('renders a trailing widget when one is given', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          NotificationTile(
            message: _message(),
            trailing: const Icon(Icons.more_vert),
          ),
        ),
      );

      expect(find.byIcon(Icons.more_vert), findsOneWidget);
    });

    testWidgets('offers no overflow menu when none is passed', (
      WidgetTester tester,
    ) async {
      // The member profile's Messages tab is a history, not a queue.
      await tester.pumpWidget(_wrap(NotificationTile(message: _message())));

      expect(find.byIcon(Icons.more_vert), findsNothing);
    });

    testWidgets('is tappable when a handler is given', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        _wrap(NotificationTile(message: _message(), onTap: () => taps++)),
      );

      await tester.tap(find.byType(NotificationTile));
      expect(taps, 1);
    });
  });
}
