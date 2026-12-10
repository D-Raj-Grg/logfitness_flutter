// Visits booked in the members' app, on the screens a desk actually uses.
//
// The case that matters most is the absence: an app booking that has not
// arrived offers no welcome SMS and no message sheet, and the app never calls
// `send_visitor_notification` or `visitor_notification_preview` for one -- the
// database now refuses both (`visitor_message_target`), so a button for them
// can only fail. Every other test here is about what the desk is shown instead.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/visitors/visitor.dart';
import 'package:logfitness_flutter/data/visitors/visitor_booking.dart';
import 'package:logfitness_flutter/data/visitors/visitors_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/visitors/visitor_detail_screen.dart';
import 'package:logfitness_flutter/features/visitors/visitor_list_controller.dart';
import 'package:logfitness_flutter/features/visitors/visitor_log_screen.dart';
import 'package:logfitness_flutter/features/visitors/widgets/visitor_tile.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_booking_fakes.dart';

final DateTime _today = DateTime.utc(2026, 12, 11);

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

List<dynamic> _overrides(
  FakeBookingsRepository repository,
  FakeMessagingRepository messaging, {
  StaffRole role = StaffRole.frontDesk,
  Duration? pollEvery,
}) {
  final claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: role,
    branchIds: const <String>['branch-1'],
  );
  return <dynamic>[
    visitorsRepositoryProvider.overrideWithValue(repository),
    notificationsRepositoryProvider.overrideWithValue(messaging),
    claimsProvider.overrideWithValue(claims),
    principalProvider.overrideWithValue(
      AsyncValue<Principal>.data(Principal.staff(claims)),
    ),
    if (pollEvery != null)
      visitorPollIntervalProvider.overrideWithValue(pollEvery),
  ];
}

Future<void> _pump(
  WidgetTester tester,
  Widget child,
  FakeBookingsRepository repository,
  FakeMessagingRepository messaging, {
  StaffRole role = StaffRole.frontDesk,
  Duration? pollEvery,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      // Untyped literal so inference supplies `Override`, which
      // flutter_riverpod 3.1.0 does not export (TASKS.md, Discovered).
      overrides: [
        ..._overrides(repository, messaging, role: role, pollEvery: pollEvery),
      ],
      child: MaterialApp(home: child),
    ),
  );
  await tester.pumpAndSettle();
}

/// What the shell does when a destination is picked.
Future<void> _open(WidgetTester tester, String id) async {
  ProviderScope.containerOf(
    tester.element(find.byType(VisitorLogScreen, skipOffstage: false)),
  ).read(activeStaffDestinationProvider.notifier).select(id);
  await tester.pumpAndSettle();
}

Finder _smsMenu(String id) => find.byKey(ValueKey<String>('visitor-sms-$id'));
Finder _arrivedOnRow(String id) =>
    find.byKey(ValueKey<String>('visitor-arrived-$id'));

Future<void> _openFilterMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey<String>('visitor-filter-menu')));
  await tester.pumpAndSettle();
}

void main() {
  group('VisitorTile, an app booking', () {
    testWidgets('is marked App and says the day they WANT to come',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(VisitorTile(visitor: bookingVisitor(), today: _today)),
      );

      expect(find.text('App'), findsOneWidget);
      expect(find.text('Wants to visit 12 Dec 2026'), findsOneWidget);
      // The bare date would read as a day they came.
      expect(find.text('12 Dec 2026'), findsNothing);
    });

    testWidgets('whose day has passed wanted to, and does not shout',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(
          VisitorTile(
            visitor: bookingVisitor(visitedOn: DateTime.utc(2026, 12, 5)),
            today: _today,
          ),
        ),
      );

      expect(find.text('Wanted to visit 05 Dec 2026'), findsOneWidget);
      expect(find.textContaining('Wants to visit'), findsNothing);
    });

    testWidgets('offers no SMS menu while it waits, whatever it is handed',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(
          VisitorTile(
            visitor: bookingVisitor(),
            today: _today,
            onRowAction: (VisitorRowAction _) {},
            onArrived: () {},
          ),
        ),
      );

      expect(_smsMenu('v-1'), findsNothing);
      expect(find.byIcon(Icons.sms_outlined), findsNothing);
      expect(_arrivedOnRow('v-1'), findsOneWidget);
    });

    testWidgets('Arrived is one tap', (WidgetTester tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          VisitorTile(
            visitor: bookingVisitor(),
            today: _today,
            onArrived: () => taps++,
          ),
        ),
      );

      await tester.tap(_arrivedOnRow('v-1'));

      expect(taps, 1);
    });

    testWidgets('Arrived is not offered without being handed, nor twice',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(VisitorTile(visitor: bookingVisitor(), today: _today)),
      );
      expect(_arrivedOnRow('v-1'), findsNothing);

      // A write in flight keeps the button where it is, and disabled.
      await tester.pumpWidget(
        _wrap(
          VisitorTile(
            visitor: bookingVisitor(),
            today: _today,
            onArrived: () {},
            arrivedBusy: true,
          ),
        ),
      );
      expect(
        tester.widget<FilledButton>(_arrivedOnRow('v-1')).onPressed,
        isNull,
      );
    });

    testWidgets('once arrived it is an ordinary visitor: date, SMS, no button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(
          VisitorTile(
            visitor: bookingVisitor(
              arrivedAt: DateTime.utc(2026, 12, 12, 5),
              status: VisitorStatus.contacted,
            ),
            today: _today,
            onRowAction: (VisitorRowAction _) {},
            onArrived: () {},
          ),
        ),
      );

      expect(find.text('App'), findsOneWidget);
      expect(find.text('12 Dec 2026'), findsOneWidget);
      expect(find.textContaining('to visit'), findsNothing);
      expect(_smsMenu('v-1'), findsOneWidget);
      expect(_arrivedOnRow('v-1'), findsNothing);
    });

    testWidgets('a desk visitor carries no App mark', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          VisitorTile(
            visitor: bookingVisitor(source: kVisitorSourceDesk),
            today: _today,
            onRowAction: (VisitorRowAction _) {},
            onArrived: () {},
          ),
        ),
      );

      expect(find.text('App'), findsNothing);
      expect(_arrivedOnRow('v-1'), findsNothing);
      expect(_smsMenu('v-1'), findsOneWidget);
    });

    testWidgets('shows the hints, and the member match opens the member',
        (WidgetTester tester) async {
      String? opened;
      await tester.pumpWidget(
        _wrap(
          VisitorTile(
            visitor: bookingVisitor(),
            today: _today,
            hint: const AppBookingHint(
              member: AppBookingMemberMatch(id: 'm-94', memberCode: 'M00094'),
              visitedBefore: true,
            ),
            onOpenMember: (String id) => opened = id,
          ),
        ),
      );

      expect(find.text('Matches member M00094'), findsOneWidget);
      expect(find.text('Visited before'), findsOneWidget);

      await tester.tap(find.text('Matches member M00094'));
      expect(opened, 'm-94');
    });

    testWidgets('no hint, no hint lines', (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(
          VisitorTile(
            visitor: bookingVisitor(),
            today: _today,
            hint: const AppBookingHint(),
          ),
        ),
      );

      expect(find.textContaining('Matches member'), findsNothing);
      expect(find.text('Visited before'), findsNothing);
    });
  });

  group('VisitorLogScreen', () {
    testWidgets('puts the count of new bookings on the From app entry',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()])
        ..newBookings = 3;
      await _pump(
        tester,
        const VisitorLogScreen(),
        repository,
        FakeMessagingRepository(),
      );
      await _openFilterMenu(tester);

      expect(find.text('From app'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('visitor-source-app')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      // Scoped like the list: this front desk covers branch-1.
      expect(repository.countCalls.last, <String>['branch-1']);
    });

    testWidgets('no new bookings, no number', (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()]);
      await _pump(
        tester,
        const VisitorLogScreen(),
        repository,
        FakeMessagingRepository(),
      );

      await _openFilterMenu(tester);
      expect(
        find.byKey(const ValueKey<String>('visitor-source-app-count')),
        findsNothing,
      );
    });

    testWidgets('the entry narrows the log to app bookings, and back',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()]);
      await _pump(
        tester,
        const VisitorLogScreen(),
        repository,
        FakeMessagingRepository(),
      );
      expect(repository.listCalls.last.source, isNull);

      await _openFilterMenu(tester);
      await tester.tap(find.byKey(const ValueKey<String>('visitor-source-app')));
      await tester.pumpAndSettle();
      expect(repository.listCalls.last.source, kVisitorSourceApp);

      await _openFilterMenu(tester);
      await tester.tap(find.byKey(const ValueKey<String>('visitor-source-app')));
      await tester.pumpAndSettle();
      expect(repository.listCalls.last.source, isNull);
    });

    testWidgets('an app booking row carries its hints',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()])
        ..hints = <String, AppBookingHint>{
          'v-1': const AppBookingHint(
            member: AppBookingMemberMatch(id: 'm-94', memberCode: 'M00094'),
            visitedBefore: true,
          ),
        };
      await _pump(
        tester,
        const VisitorLogScreen(),
        repository,
        FakeMessagingRepository(),
      );

      expect(find.text('Matches member M00094'), findsOneWidget);
      expect(find.text('Visited before'), findsOneWidget);
    });

    testWidgets('a waiting booking offers Arrived and no message action, '
        'and nothing is ever sent', (WidgetTester tester) async {
      final repository = FakeBookingsRepository(
        rows: <Visitor>[
          bookingVisitor(),
          bookingVisitor(id: 'v-2', name: 'Bikash Rai', source: kVisitorSourceDesk),
        ],
      );
      final messaging = FakeMessagingRepository();
      await _pump(tester, const VisitorLogScreen(), repository, messaging);

      expect(_arrivedOnRow('v-1'), findsOneWidget);
      expect(_smsMenu('v-1'), findsNothing);
      // The walk-in beside it keeps its menu: the rule is about the booking.
      expect(_smsMenu('v-2'), findsOneWidget);
      expect(_arrivedOnRow('v-2'), findsNothing);
      expect(messaging.sends, isEmpty);
      expect(messaging.previews, isEmpty);
    });

    testWidgets('Arrived writes, says so, and the row becomes an ordinary one',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()]);
      final messaging = FakeMessagingRepository();
      await _pump(tester, const VisitorLogScreen(), repository, messaging);

      await tester.tap(_arrivedOnRow('v-1'));
      await tester.pumpAndSettle();

      expect(repository.arrivedCalls, <String>['v-1']);
      expect(find.text('Marked arrived.'), findsOneWidget);
      // Re-read after the write: the button is gone and the SMS menu is back.
      expect(_arrivedOnRow('v-1'), findsNothing);
      expect(_smsMenu('v-1'), findsOneWidget);
      // Arriving is the RPC's welcome, not the app's.
      expect(messaging.sends, isEmpty);
    });

    testWidgets('a refusal is shown as the database wrote it, and the row stays',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()])
        ..arrivedError = markVisitorArrivedFailure(
          const PostgrestException(
            message: 'You cannot change a visitor logged at another branch',
            code: '42501',
          ),
        );
      await _pump(
        tester,
        const VisitorLogScreen(),
        repository,
        FakeMessagingRepository(),
      );

      await tester.tap(_arrivedOnRow('v-1'));
      await tester.pumpAndSettle();

      expect(
        find.text('You cannot change a visitor logged at another branch'),
        findsOneWidget,
      );
      expect(find.text('Marked arrived.'), findsNothing);
      // Not optimistic: the row is exactly where it was.
      expect(find.text('Anjali Shrestha'), findsOneWidget);
      expect(_arrivedOnRow('v-1'), findsOneWidget);
    });

    testWidgets('a double tap from two desks reads as a fact',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()])
        ..arrivedError = markVisitorArrivedFailure(
          const PostgrestException(
            message: 'That visitor has already been marked arrived',
            code: '23514',
          ),
        );
      await _pump(
        tester,
        const VisitorLogScreen(),
        repository,
        FakeMessagingRepository(),
      );

      await tester.tap(_arrivedOnRow('v-1'));
      await tester.pumpAndSettle();

      expect(
        find.text('That visitor has already been marked arrived'),
        findsOneWidget,
      );
    });

    testWidgets('a trainer is not offered Arrived', (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()]);
      await _pump(
        tester,
        const VisitorLogScreen(),
        repository,
        FakeMessagingRepository(),
        role: StaffRole.trainer,
      );

      expect(find.text('Anjali Shrestha'), findsOneWidget);
      expect(_arrivedOnRow('v-1'), findsNothing);
      expect(_smsMenu('v-1'), findsNothing);
    });

    testWidgets('looks for new bookings on a timer, and again on resume',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()]);
      await _pump(
        tester,
        const VisitorLogScreen(),
        repository,
        FakeMessagingRepository(),
        pollEvery: const Duration(seconds: 45),
      );
      await _open(tester, 'visitors');
      final listCalls = repository.listCalls.length;
      final countCalls = repository.countCalls.length;

      // A new booking arrives while the log is open.
      repository.rows = <Visitor>[
        bookingVisitor(),
        bookingVisitor(id: 'v-2', name: 'Bikash Rai'),
      ];
      repository.newBookings = 2;
      await tester.pump(const Duration(seconds: 44));
      expect(repository.listCalls, hasLength(listCalls));

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(repository.listCalls.length, greaterThan(listCalls));
      expect(repository.countCalls.length, greaterThan(countCalls));
      expect(find.text('Bikash Rai'), findsOneWidget);
    });

    testWidgets('looks only while the log is the screen being looked at',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()]);
      await _pump(
        tester,
        const VisitorLogScreen(),
        repository,
        FakeMessagingRepository(),
        pollEvery: const Duration(seconds: 45),
      );

      // Another destination is on screen: the log stays mounted and silent.
      var calls = repository.listCalls.length;
      await tester.pump(const Duration(minutes: 5));
      expect(repository.listCalls, hasLength(calls));

      // Coming to it reads once, at once.
      await _open(tester, 'visitors');
      expect(repository.listCalls, hasLength(calls + 1));

      // A route on top of it.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push<void>(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
      );
      await tester.pumpAndSettle();
      calls = repository.listCalls.length;
      await tester.pump(const Duration(minutes: 5));
      expect(repository.listCalls, hasLength(calls));
      navigator.pop();
      await tester.pumpAndSettle();
      expect(repository.listCalls, hasLength(calls + 1));

      // And away again.
      await _open(tester, 'members');
      calls = repository.listCalls.length;
      await tester.pump(const Duration(minutes: 5));
      expect(repository.listCalls, hasLength(calls));
    });
  });

  group('VisitorDetailScreen, an app booking that has not arrived', () {
    testWidgets('offers Arrived and no message action, and sends nothing',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()]);
      final messaging = FakeMessagingRepository();
      await _pump(
        tester,
        const VisitorDetailScreen(visitorId: 'v-1'),
        repository,
        messaging,
      );

      expect(find.byKey(const ValueKey<String>('visitor-arrived')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('visitor-send-welcome')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('visitor-send-message')),
        findsNothing,
      );
      expect(find.text('Send welcome SMS'), findsNothing);
      expect(find.text('Send message…'), findsNothing);
      expect(messaging.sends, isEmpty);
      expect(messaging.previews, isEmpty);
      // The rest of the screen is the same as for any open visitor.
      expect(find.text('Convert to member'), findsOneWidget);
      expect(find.text('App'), findsOneWidget);
    });

    testWidgets('says what the dates are, not that they walked in',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(
        rows: <Visitor>[bookingVisitor(visitedOn: DateTime.utc(2099, 1, 1))],
      );
      await _pump(
        tester,
        const VisitorDetailScreen(visitorId: 'v-1'),
        repository,
        FakeMessagingRepository(),
      );

      expect(find.textContaining('Wants to visit 01 Jan 2099'), findsWidgets);
      expect(find.text('Booked in the app'), findsOneWidget);
      expect(find.text('Walked in'), findsNothing);
    });

    testWidgets('Arrived writes, then the message actions come back',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()]);
      final messaging = FakeMessagingRepository();
      await _pump(
        tester,
        const VisitorDetailScreen(visitorId: 'v-1'),
        repository,
        messaging,
      );

      await tester.tap(find.byKey(const ValueKey<String>('visitor-arrived')));
      await tester.pumpAndSettle();

      expect(repository.arrivedCalls, <String>['v-1']);
      expect(find.text('Marked arrived.'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('visitor-arrived')), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('visitor-send-welcome')),
        findsOneWidget,
      );
      expect(find.text('Arrived'), findsOneWidget); // the timeline event
      expect(messaging.sends, isEmpty);
    });

    testWidgets('a refusal is the database\'s own sentence',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()])
        ..arrivedError = markVisitorArrivedFailure(
          const PostgrestException(
            message: 'Only a visit booked in the app can be marked arrived',
            code: '23514',
          ),
        );
      await _pump(
        tester,
        const VisitorDetailScreen(visitorId: 'v-1'),
        repository,
        FakeMessagingRepository(),
      );

      await tester.tap(find.byKey(const ValueKey<String>('visitor-arrived')));
      await tester.pumpAndSettle();

      expect(
        find.text('Only a visit booked in the app can be marked arrived'),
        findsOneWidget,
      );
    });

    testWidgets('a trainer sees neither Arrived nor messages',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(rows: <Visitor>[bookingVisitor()]);
      await _pump(
        tester,
        const VisitorDetailScreen(visitorId: 'v-1'),
        repository,
        FakeMessagingRepository(),
        role: StaffRole.trainer,
      );

      expect(find.byKey(const ValueKey<String>('visitor-arrived')), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('visitor-send-welcome')),
        findsNothing,
      );
    });
  });

  group('VisitorDetailScreen, everyone else', () {
    testWidgets('a desk visitor keeps the welcome and message actions',
        (WidgetTester tester) async {
      final repository = FakeBookingsRepository(
        rows: <Visitor>[bookingVisitor(source: kVisitorSourceDesk)],
      );
      await _pump(
        tester,
        const VisitorDetailScreen(visitorId: 'v-1'),
        repository,
        FakeMessagingRepository(),
      );

      expect(
        find.byKey(const ValueKey<String>('visitor-send-welcome')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('visitor-arrived')), findsNothing);
      expect(find.text('App'), findsNothing);
      expect(find.text('Walked in'), findsOneWidget);
    });
  });
}
