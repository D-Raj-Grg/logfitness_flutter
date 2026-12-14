// The Phone screens, driven the way a person does: opening Phone, searching,
// opening a thread, writing to a number, replying, reading the calls, and --
// as the owner -- changing the list of numbers that get no offers.
//
// What this file is for beyond "it renders":
//   - Phone reads nothing until it is the destination on screen, and its 45 s
//     poll runs only while it is on screen, in the foreground, and on top;
//   - opening a thread marks it read, once, and not when there is nothing to
//     mark;
//   - the sentences a person is shown for a bad number or a too-long message
//     are the ones the console shows.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/auth/auth_controller.dart';
import 'package:logfitness_flutter/features/phone/inbox_screen.dart';
import 'package:logfitness_flutter/features/phone/new_message_sheet.dart';
import 'package:logfitness_flutter/features/phone/opt_outs_tab.dart';
import 'package:logfitness_flutter/features/phone/phone_actions_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_polling.dart';
import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';
import 'package:logfitness_flutter/features/phone/thread_screen.dart';
import 'package:logfitness_flutter/features/phone/widgets/message_status.dart';
import 'package:logfitness_flutter/features/phone/widgets/reply_composer.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'phone_fakes.dart';

const String _sita = '9812345678';

/// Pumps the Phone screen as [role] would reach it, with Phone NOT yet the
/// destination on screen -- like the shell at launch. Tests that want it on
/// screen call [_showPhone].
Future<ProviderContainer> _pump(
  WidgetTester tester,
  FakePhoneRepository phone, {
  StaffRole role = StaffRole.owner,
}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final claims = AppClaims(
    orgId: 'org-1',
    staffId: 'staff-1',
    staffRole: role,
    branchIds: const <String>['branch-1'],
  );
  await tester.pumpWidget(
    ProviderScope(
      // A first-load failure would otherwise be retried for ~38 s behind a
      // spinner (Riverpod 3's default), and no test here is about that.
      retry: (int count, Object error) => null,
      overrides: [
        principalProvider.overrideWithValue(
          AsyncValue<Principal>.data(Principal.staff(claims)),
        ),
        claimsProvider.overrideWithValue(claims),
        phoneRepositoryProvider.overrideWithValue(phone),
      ],
      child: MaterialApp(theme: appLightTheme, home: const PhoneInboxScreen()),
    ),
  );
  await tester.pump();
  return ProviderScope.containerOf(
    tester.element(find.byType(PhoneInboxScreen)),
  );
}

Future<void> _select(
  WidgetTester tester,
  ProviderContainer container,
  String id,
) async {
  container.read(activeStaffDestinationProvider.notifier).select(id);
  await tester.pumpAndSettle();
}

Future<void> _showPhone(WidgetTester tester, ProviderContainer c) =>
    _select(tester, c, kPhoneDestinationId);

/// Takes the tree down, so the poll timer is cancelled before the test ends.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

Future<void> _openTab(WidgetTester tester, PhoneTab tab) async {
  await tester.tap(find.byKey(phoneTabKey(tab)));
  await tester.pumpAndSettle();
}

void main() {
  group('the inbox', () {
    testWidgets('reads nothing until Phone is the destination on screen', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
      );
      final container = await _pump(tester, phone);

      expect(phone.log, isEmpty);
      expect(find.text('Sita Rai'), findsNothing);

      await _showPhone(tester, container);

      expect(phone.count('phoneConversations'), 1);
      expect(find.text('Sita Rai'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('lists who wrote, with a number where there is no name', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        conversations: [
          conversation(
            _sita,
            memberName: 'Sita Rai',
            body: 'Is the gym open tomorrow?',
            unread: 2,
          ),
          conversation('9841000000', body: 'Wrong number'),
          conversation(
            '9851000000',
            visitorName: 'Hari',
            body: 'Yes, 6am to 9pm.',
            dir: PhoneDirection.outbound,
          ),
        ],
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);

      expect(find.text('Sita Rai'), findsOneWidget);
      expect(find.text('Is the gym open tomorrow?'), findsOneWidget);
      expect(find.text('2'), findsWidgets, reason: 'the unread count');
      expect(find.text('9841-000-000'), findsOneWidget);
      expect(find.text('Hari'), findsOneWidget);
      expect(find.text('You: Yes, 6am to 9pm.'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an empty inbox says how to start', (tester) async {
      final container = await _pump(tester, FakePhoneRepository());
      await _showPhone(tester, container);

      expect(find.textContaining('No messages yet'), findsOneWidget);
      expect(find.textContaining('Start one with New message'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('with every conversation loaded, search filters on the phone '
        'and says when nothing matches', (tester) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);

      await tester.enterText(find.byKey(phoneSearchKey), 'zzz');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(phone.log, isNot(contains('phoneConversations(zzz)')));
      expect(find.textContaining('No conversations match'), findsOneWidget);
      expect(
        find.textContaining('Try a name or part of the number'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Sita Rai'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the search the box shows is the search the list applies, '
        'after a trip to another tab', (tester) async {
      final phone = FakePhoneRepository(
        conversations: [
          conversation(_sita, memberName: 'Sita Rai'),
          conversation('9841000000', memberName: 'Hari Gurung'),
        ],
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      expect(find.text('Hari Gurung'), findsOneWidget);

      await tester.enterText(find.byKey(phoneSearchKey), 'sita');
      await tester.pump();
      // The clear button follows what is typed, before anything is submitted.
      expect(find.byTooltip('Clear search'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Sita Rai'), findsOneWidget);
      expect(find.text('Hari Gurung'), findsNothing);

      await _openTab(tester, PhoneTab.calls);
      await _openTab(tester, PhoneTab.messages);

      expect(
        tester.widget<TextField>(find.byKey(phoneSearchKey)).controller!.text,
        'sita',
      );
      expect(find.text('Sita Rai'), findsOneWidget);
      expect(
        find.text('Hari Gurung'),
        findsNothing,
        reason: 'the box says sita, so the list must be filtered to sita',
      );
      expect(phone.log, isNot(contains('phoneConversations(sita)')));

      // And clearing still works from here.
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Hari Gurung'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('each tab carries what is waiting in it', (tester) async {
      final phone = FakePhoneRepository(
        counts: const PhoneUnreadCounts(sms: 3, calls: 1),
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);

      expect(
        find.descendant(
          of: find.byKey(phoneTabKey(PhoneTab.messages)),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(phoneTabKey(PhoneTab.calls)),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('a failed first read shows the failure, with a way to retry', (
      tester,
    ) async {
      final phone = FakePhoneRepository()
        ..failNext['phoneConversations'] = const PostgrestException(
          message: 'Only the owner or a manager can use the phone',
          code: '42501',
        );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);

      // The database's own sentence, not the generic refusal line.
      expect(
        find.text('Only the owner or a manager can use the phone'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(phone.count('phoneConversations'), 2);
      expect(find.text('Try again'), findsNothing);
      await _unmount(tester);
    });
  });

  group('polling', () {
    testWidgets('re-reads every 45 s while on screen, and not from another '
        'destination', (tester) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      expect(phone.count('phoneConversations'), 1);

      await tester.pump(kPhonePollInterval + const Duration(seconds: 1));
      await tester.pump();
      expect(phone.count('phoneConversations'), 2);
      expect(phone.count('phoneUnreadCounts'), greaterThanOrEqualTo(2));

      // Another destination comes on screen: no timer at all.
      await _select(tester, container, 'members');
      final before = phone.log.length;
      await tester.pump(kPhonePollInterval * 3);
      await tester.pump();
      expect(phone.log.length, before);

      // And back: it reads at once, not after the next tick.
      await _showPhone(tester, container);
      expect(phone.count('phoneConversations'), 3);
      await _unmount(tester);
    });

    testWidgets('does not poll while the app is in the background, and reads '
        'when it returns', (tester) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      expect(phone.count('phoneConversations'), 1);

      // Flutter only allows the legal path between states.
      for (final state in <AppLifecycleState>[
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(kPhonePollInterval * 3);
      expect(phone.count('phoneConversations'), 1);

      for (final state in <AppLifecycleState>[
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(phone.count('phoneConversations'), 2);
      await _unmount(tester);
    });

    testWidgets('the inbox stays quiet while a thread is open over it', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
        threads: {
          _sita: thread(_sita, [
            inbound('i1', read: true),
          ], memberName: 'Sita Rai'),
        },
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await tester.tap(find.text('Sita Rai'));
      await tester.pumpAndSettle();
      expect(find.byType(PhoneThreadScreen), findsOneWidget);
      expect(phone.count('phoneThread'), 1);

      await tester.pump(kPhonePollInterval + const Duration(seconds: 1));
      await tester.pump();

      // The thread reads itself; the inbox underneath does not.
      expect(phone.count('phoneThread'), 2);
      expect(phone.count('phoneConversations'), 1);
      await _unmount(tester);
    });
  });

  group('a thread', () {
    testWidgets('marks itself read on open, and shows what was said', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai', unread: 1)],
        counts: const PhoneUnreadCounts(sms: 1, calls: 0),
        threads: {
          _sita: thread(_sita, [
            outbound('o1', body: 'Yes, 6am to 9pm.'),
            inbound('i1', body: 'Thank you!'),
          ], memberName: 'Sita Rai'),
        },
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      expect(phone.count('phoneMarkRead'), 0);

      await tester.tap(find.text('Sita Rai'));
      await tester.pumpAndSettle();

      expect(find.byType(PhoneThreadScreen), findsOneWidget);
      expect(find.text('Thank you!'), findsOneWidget);
      expect(find.text('Yes, 6am to 9pm.'), findsOneWidget);
      expect(phone.log, contains('phoneThread($_sita)'));
      expect(phone.count('phoneMarkRead'), 1);
      expect(phone.log, contains('phoneMarkRead($_sita)'));
      await _unmount(tester);
    });

    testWidgets('does not mark a thread read when nothing in it is unread', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
        threads: {
          _sita: thread(_sita, [inbound('i1', read: true)]),
        },
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await tester.tap(find.text('Sita Rai'));
      await tester.pumpAndSettle();

      expect(find.byType(PhoneThreadScreen), findsOneWidget);
      expect(phone.count('phoneMarkRead'), 0);
      await _unmount(tester);
    });

    testWidgets('says what the SIM did about STOP and START, and who the '
        'sender is', (tester) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
        threads: {
          _sita: thread(
            _sita,
            [
              inbound(
                'i1',
                body: 'STOP',
                keyword: PhoneKeyword.stop,
                read: true,
              ),
              inbound(
                'i2',
                body: 'START',
                keyword: PhoneKeyword.start,
                read: true,
                at: DateTime.utc(2026, 12, 10, 4),
              ),
            ],
            memberName: 'Sita Rai',
            optedOut: true,
          ),
        },
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await tester.tap(find.text('Sita Rai'));
      await tester.pumpAndSettle();

      expect(
        find.text('Opted out of offers. Reminders and receipts still go.'),
        findsOneWidget,
      );
      expect(find.text('Opted back in to offers.'), findsOneWidget);
      expect(find.text('Member M00094'), findsOneWidget);
      expect(find.text('Opted out of offers'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an empty thread invites the first message', (tester) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await tester.tap(find.text('Sita Rai'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('No messages with this number yet'),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('a number that is not a Nepali mobile cannot be answered', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        conversations: [conversation('NTC', body: 'Your pack expires')],
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await tester.tap(find.textContaining('Your pack expires'));
      await tester.pumpAndSettle();

      expect(find.byKey(replyFieldKey), findsNothing);
      expect(
        find.textContaining('Replies go to Nepali mobile numbers only'),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('a reply is sent to the thread number and clears the box', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
        threads: {
          _sita: thread(_sita, [inbound('i1', read: true)]),
        },
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await tester.tap(find.text('Sita Rai'));
      await tester.pumpAndSettle();

      // Nothing to send yet.
      expect(
        tester.widget<IconButton>(find.byKey(replySendKey)).onPressed,
        isNull,
      );

      await tester.enterText(find.byKey(replyFieldKey), 'See you at 6');
      await tester.pump();
      await tester.tap(find.byKey(replySendKey));
      await tester.pumpAndSettle();

      expect(phone.sent, ['$_sita|See you at 6']);
      expect(
        tester.widget<TextField>(find.byKey(replyFieldKey)).controller!.text,
        isEmpty,
      );
      // No toast, as on the console: the message shows in the thread with a
      // clock, and the thread was read again to show it.
      expect(phone.count('phoneThread'), 2);
      await _unmount(tester);
    });

    testWidgets('a too-long reply is refused with the console sentence', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        conversations: [conversation(_sita, memberName: 'Sita Rai')],
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await tester.tap(find.text('Sita Rai'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(replyFieldKey), 'a' * 1001);
      await tester.pump();

      expect(find.text('A message is at most 1000 characters'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byKey(replySendKey)).onPressed,
        isNull,
      );
      expect(phone.sent, isEmpty);
      await _unmount(tester);
    });

    testWidgets('a refused reply keeps what was typed', (tester) async {
      final phone =
          FakePhoneRepository(
              conversations: [conversation(_sita, memberName: 'Sita Rai')],
            )
            ..failNext['phoneSend'] = const PostgrestException(
              message: 'Only the owner or a manager can use the phone',
              code: '42501',
            );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await tester.tap(find.text('Sita Rai'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(replyFieldKey), 'See you at 6');
      await tester.pump();
      await tester.tap(find.byKey(replySendKey));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byKey(replyFieldKey)).controller!.text,
        'See you at 6',
      );
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('Only the owner or a manager can use the phone'),
        ),
        findsOneWidget,
      );
      await _unmount(tester);
    });
  });

  group('a new message', () {
    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.byKey(phoneNewMessageKey));
      await tester.pumpAndSettle();
      expect(find.byKey(newMessageToKey), findsOneWidget);
    }

    testWidgets('a number that is not a Nepali mobile is refused before '
        'anything is sent', (tester) async {
      final phone = FakePhoneRepository();
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await openSheet(tester);

      await tester.enterText(find.byKey(newMessageToKey), '12345678');
      await tester.enterText(find.byKey(newMessageBodyKey), 'Hello');
      await tester.pump();
      await tester.tap(find.byKey(newMessageSendKey));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter a Nepali mobile number (98XXXXXXXX)'),
        findsOneWidget,
      );
      expect(phone.sent, isEmpty);
      expect(phone.count('phoneSend'), 0);
      expect(
        find.byKey(newMessageToKey),
        findsOneWidget,
        reason: 'sheet stays',
      );
      await _unmount(tester);
    });

    testWidgets('Send waits for a message, and a long one is refused', (
      tester,
    ) async {
      final container = await _pump(tester, FakePhoneRepository());
      await _showPhone(tester, container);
      await openSheet(tester);

      await tester.enterText(find.byKey(newMessageToKey), _sita);
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byKey(newMessageSendKey)).onPressed,
        isNull,
        reason: 'no message yet',
      );

      await tester.enterText(find.byKey(newMessageBodyKey), 'a' * 1001);
      await tester.pump();
      expect(find.text('A message is at most 1000 characters'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byKey(newMessageSendKey)).onPressed,
        isNull,
      );
      await _unmount(tester);
    });

    testWidgets('stays while sending, then says the message may have gone', (
      tester,
    ) async {
      final phone = FakePhoneRepository()
        ..sendGate = Completer<void>()
        ..failNext['phoneSend'] = TimeoutException('lost');
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await openSheet(tester);

      await tester.enterText(find.byKey(newMessageToKey), _sita);
      await tester.enterText(find.byKey(newMessageBodyKey), 'Welcome back');
      await tester.pump();
      await tester.tap(find.byKey(newMessageSendKey));
      await tester.pump();
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(newMessageToKey), findsOneWidget);

      phone.sendGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text(kPhoneMaybeSent), findsOneWidget);
      expect(find.textContaining('nothing was saved'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('a good number queues the message, closes the sheet and '
        'opens that thread', (tester) async {
      final phone = FakePhoneRepository();
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await openSheet(tester);

      await tester.enterText(find.byKey(newMessageToKey), '98-12345678');
      await tester.enterText(find.byKey(newMessageBodyKey), 'Welcome back');
      await tester.pump();
      await tester.tap(find.byKey(newMessageSendKey));
      await tester.pumpAndSettle();

      expect(phone.sent, hasLength(1));
      expect(phone.sent.single, endsWith('|Welcome back'));
      expect(find.byKey(newMessageToKey), findsNothing);
      expect(find.byType(PhoneThreadScreen), findsOneWidget);
      expect(find.text(kPhoneQueuedNewMessage), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('calls', () {
    testWidgets('lists the calls, marks them seen once, and says what '
        'happened to each', (tester) async {
      final phone = FakePhoneRepository(
        calls: [
          call('c1', memberName: 'Sita Rai'),
          call(
            'c2',
            from: null,
            forwardTo: '9800000000',
            startedAt: DateTime.utc(2026, 12, 9, 2),
            seenAt: DateTime.utc(2026, 12, 9, 3),
          ),
        ],
        counts: const PhoneUnreadCounts(sms: 0, calls: 1),
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await _openTab(tester, PhoneTab.calls);

      expect(find.text('Sita Rai'), findsOneWidget);
      expect(find.text('Hidden number'), findsOneWidget);
      expect(find.byIcon(Icons.phone_missed_outlined), findsOneWidget);
      expect(find.byIcon(Icons.phone_forwarded_outlined), findsOneWidget);
      expect(find.text('Forwarded to 9800-000-000'), findsOneWidget);
      expect(find.text('New'), findsOneWidget, reason: 'only the unseen one');
      expect(phone.count('phoneMarkCallsSeen'), 1);
      await _unmount(tester);
    });

    testWidgets('an empty log says where forwarding is set', (tester) async {
      final container = await _pump(tester, FakePhoneRepository());
      await _showPhone(tester, container);
      await _openTab(tester, PhoneTab.calls);

      expect(find.textContaining('No calls yet'), findsOneWidget);
      expect(find.textContaining('web console'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('does not mark anything seen when nothing is unseen', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        calls: [call('c1', memberName: 'Sita Rai', seenAt: DateTime.utc(2026))],
      );
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await _openTab(tester, PhoneTab.calls);

      expect(find.text('Sita Rai'), findsOneWidget);
      expect(phone.count('phoneMarkCallsSeen'), 0);
      await _unmount(tester);
    });
  });

  group('opt-outs', () {
    testWidgets('a manager reads the list and is told it is the owner\'s', (
      tester,
    ) async {
      final phone = FakePhoneRepository(
        optOuts: [
          optOut(_sita),
          optOut('9841000000', source: 'staff'),
        ],
      );
      final container = await _pump(tester, phone, role: StaffRole.manager);
      await _showPhone(tester, container);
      await _openTab(tester, PhoneTab.optOuts);

      expect(find.text(kOptOutsOwnersNote), findsOneWidget);
      expect(find.text('Only the owner can change this.'), findsOneWidget);
      expect(find.text('9812-345-678'), findsOneWidget);
      expect(find.textContaining('Texted STOP'), findsOneWidget);
      expect(find.textContaining('Added by staff'), findsOneWidget);
      expect(find.byKey(optOutNumberKey), findsNothing);
      expect(find.byKey(optOutAddKey), findsNothing);
      expect(find.text('Remove'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('an empty list says so', (tester) async {
      final container = await _pump(tester, FakePhoneRepository());
      await _showPhone(tester, container);
      await _openTab(tester, PhoneTab.optOuts);

      expect(find.text('Nobody has opted out.'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the owner adds a number, refused first if it is not a '
        'Nepali mobile', (tester) async {
      final phone = FakePhoneRepository();
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await _openTab(tester, PhoneTab.optOuts);

      await tester.enterText(find.byKey(optOutNumberKey), '12345678');
      await tester.tap(find.byKey(optOutAddKey));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a Nepali mobile number (98XXXXXXXX)'),
        findsOneWidget,
      );
      expect(phone.count('phoneSetOptOut'), 0);

      await tester.enterText(find.byKey(optOutNumberKey), '98123-45678');
      await tester.tap(find.byKey(optOutAddKey));
      await tester.pumpAndSettle();

      expect(phone.log, contains('phoneSetOptOut($_sita,true)'));
      expect(find.text('9812-345-678'), findsOneWidget);
      expect(find.text(kPhoneOptOutAdded), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(optOutNumberKey)).controller!.text,
        isEmpty,
      );
      await _unmount(tester);
    });

    testWidgets('the owner removes a number', (tester) async {
      final phone = FakePhoneRepository(optOuts: [optOut(_sita)]);
      final container = await _pump(tester, phone);
      await _showPhone(tester, container);
      await _openTab(tester, PhoneTab.optOuts);

      await tester.tap(find.byKey(optOutRemoveKey(_sita)));
      await tester.pumpAndSettle();

      expect(phone.log, contains('phoneSetOptOut($_sita,false)'));
      expect(find.text('Nobody has opted out.'), findsOneWidget);
      expect(find.text(kPhoneOptOutRemoved), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('message status', () {
    PhoneStatusLook look(
      NotificationStatus status, {
      PhoneDeliveryStatus? delivery,
      String? error,
    }) => phoneStatusLook(
      outbound('o', status: status, delivery: delivery, lastError: error),
    );

    test('mirrors the console table', () {
      expect(look(NotificationStatus.queued).label, 'Waiting to send');
      expect(look(NotificationStatus.sending).label, 'Sending');
      expect(look(NotificationStatus.sent).label, 'Sent');
      expect(
        look(
          NotificationStatus.sent,
          delivery: PhoneDeliveryStatus.pending,
        ).label,
        'Sent',
      );
      expect(
        look(
          NotificationStatus.sent,
          delivery: PhoneDeliveryStatus.delivered,
        ).label,
        'Delivered',
      );
      expect(look(NotificationStatus.cancelled).label, 'Cancelled');
    });

    test('only a failure is a problem, and a delivery failure says why', () {
      final failed = look(NotificationStatus.failed, error: 'no credit');
      expect(failed.isProblem, isTrue);
      expect(failed.detail, 'no credit');

      final notDelivered = look(
        NotificationStatus.sent,
        delivery: PhoneDeliveryStatus.failed,
      );
      expect(notDelivered.isProblem, isTrue);
      expect(notDelivered.label, 'Not delivered');
      expect(
        notDelivered.detail,
        'The network could not deliver it to the phone.',
      );

      expect(look(NotificationStatus.queued).isProblem, isFalse);
    });

    test('skipped and cancelled are not failures', () {
      final optedOut = look(NotificationStatus.skipped, error: 'opted out');
      expect(optedOut.label, 'Skipped: opted out');
      expect(optedOut.isProblem, isFalse);
      expect(look(NotificationStatus.skipped).label, 'Not sent');
      expect(look(NotificationStatus.cancelled).isProblem, isFalse);
    });
  });
}
