// "Send now" on the reminder rows of Settings -> Notifications: who gets a
// button, what the sheet says before anything goes out, and what it does when
// the owner presses Send.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/announcements/announcements_repository.dart';
import 'package:logfitness_flutter/data/notifications/notification_rule.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/send_now.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/settings/notifications/rules_form.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

NotificationRule _rule(
  String id,
  NotificationEvent event, {
  int offsetDays = 0,
}) => NotificationRule(
  id: id,
  orgId: 'org-1',
  event: event,
  channel: NotificationChannel.sms,
  enabled: true,
  offsetDays: offsetDays,
  minAmountPaisa: 0,
  repeatAfterDays: 7,
  sendAtLocal: '09:00:00',
  createdAt: DateTime.utc(2026, 9, 1),
  updatedAt: DateTime.utc(2026, 9, 1),
);

class _FakeNotifications implements NotificationsRepository {
  _FakeNotifications(this.rules);

  List<NotificationRule> rules;
  SendNowPreview preview = const SendNowPreview(
    total: 12,
    recent: 3,
    noNumber: 1,
    canSend: true,
    sampleName: 'Ram Thapa',
    sampleBody: 'Hi Ram, your plan ends on 16 Sep 2026.',
  );
  Object? previewError;
  Object? sendError;
  final List<NotificationEvent> previewCalls = <NotificationEvent>[];
  final List<(NotificationEvent, bool)> sendCalls =
      <(NotificationEvent, bool)>[];

  @override
  Future<List<NotificationRule>> listNotificationRules() async => rules;

  @override
  Future<SendNowPreview> previewSendNow(NotificationEvent event) async {
    previewCalls.add(event);
    if (previewError != null) throw previewError!;
    return preview;
  }

  @override
  Future<SendNowResult> sendNotificationNow(
    NotificationEvent event, {
    bool includeRecent = false,
  }) async {
    sendCalls.add((event, includeRecent));
    if (sendError != null) throw sendError!;
    return SendNowResult(
      queued: preview.reach(includeRecent: includeRecent),
      noNumber: preview.noNumber,
      skippedRecent: includeRecent ? 0 : preview.recent,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeAnnouncements implements AnnouncementsRepository {
  final List<(String, String)> testCalls = <(String, String)>[];

  @override
  Future<String> sendAnnouncementTest({
    required String body,
    required String to,
    String? title,
    NotificationChannel channel = NotificationChannel.sms,
  }) async {
    testCalls.add((body, to));
    return 'msg-1';
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester,
  _FakeNotifications notifications, {
  _FakeAnnouncements? announcements,
  bool owner = true,
}) async {
  tester.view.physicalSize = const Size(360 * 3, 1800 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        notificationsRepositoryProvider.overrideWithValue(notifications),
        announcementsRepositoryProvider.overrideWithValue(
          announcements ?? _FakeAnnouncements(),
        ),
        staffCapabilitiesProvider.overrideWithValue(
          owner
              ? const <StaffCapability>{StaffCapability.configureNotifications}
              : const <StaffCapability>{},
        ),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        home: const Scaffold(body: SingleChildScrollView(child: RulesForm())),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _sendNow(String ruleId) =>
    find.byKey(ValueKey<String>('rule-send-now-$ruleId'));

Future<void> _open(WidgetTester tester, String ruleId) async {
  await tester.ensureVisible(_sendNow(ruleId));
  await tester.tap(_sendNow(ruleId));
  await tester.pumpAndSettle();
}

Finder _text(String text) => find.text(text);

FilledButton _sendButton(WidgetTester tester) => tester.widget<FilledButton>(
  find.byWidgetPredicate(
    (Widget w) => w.key == const ValueKey<String>('send-now-send'),
  ),
);

List<NotificationRule> _allRules() => <NotificationRule>[
  _rule('renew-7', NotificationEvent.renewalReminder, offsetDays: 7),
  _rule('renew-1', NotificationEvent.renewalReminder, offsetDays: 1),
  _rule('dues', NotificationEvent.duesReminder),
  _rule('birthday', NotificationEvent.birthdayGreeting),
  _rule('visitor-welcome', NotificationEvent.visitorWelcome),
  _rule('visitor-follow', NotificationEvent.visitorFollowUp, offsetDays: 2),
  _rule('member-welcome', NotificationEvent.memberWelcome),
  _rule('receipt', NotificationEvent.paymentReceived),
  _rule('settled', NotificationEvent.duesCleared),
  _rule('renewed', NotificationEvent.membershipRenewed),
];

void main() {
  group('who gets a button', () {
    testWidgets('an owner: the four messages, on every row of each', (
      tester,
    ) async {
      await _pump(tester, _FakeNotifications(_allRules()));

      for (final String id in <String>[
        'renew-7',
        'renew-1',
        'dues',
        'birthday',
        'visitor-follow',
      ]) {
        expect(_sendNow(id), findsOneWidget, reason: id);
      }
      for (final String id in <String>[
        'visitor-welcome',
        'member-welcome',
        'receipt',
        'settled',
        'renewed',
      ]) {
        expect(_sendNow(id), findsNothing, reason: id);
      }
    });

    testWidgets('anyone else is not offered it', (tester) async {
      await _pump(tester, _FakeNotifications(_allRules()), owner: false);

      expect(find.text('Send now'), findsNothing);
    });

    testWidgets('opening it counts for that row\'s own message', (
      tester,
    ) async {
      final _FakeNotifications notifications = _FakeNotifications(_allRules());
      await _pump(tester, notifications);

      await _open(tester, 'dues');

      expect(notifications.previewCalls, <NotificationEvent>[
        NotificationEvent.duesReminder,
      ]);
    });
  });

  group('the sheet', () {
    testWidgets('says who it goes to and who would be texted', (tester) async {
      await _pump(tester, _FakeNotifications(_allRules()));

      await _open(tester, 'dues');

      expect(_text('Send the dues reminder now'), findsOneWidget);
      expect(
        _text(
          'Members with money still owing (at least the dues rule’s minimum).',
        ),
        findsOneWidget,
      );
      // 12 match, minus the 3 reminded in the last 3 days, minus 1 with no
      // number.
      expect(_text('8 people will be texted'), findsOneWidget);
      expect(
        _text(
          '12 members match · 3 already got it in the last 3 days (left out) '
          '· 1 with no usable number, left out',
        ),
        findsOneWidget,
      );
      expect(_text('Send to 8'), findsOneWidget);
    });

    testWidgets('shows one real message, worded as it goes out', (
      tester,
    ) async {
      await _pump(tester, _FakeNotifications(_allRules()));

      await _open(tester, 'renew-7');

      expect(_text('Ram Thapa would read'), findsOneWidget);
      expect(_text('Hi Ram, your plan ends on 16 Sep 2026.'), findsOneWidget);
    });

    testWidgets('each message names who it is for, visitors as visitors', (
      tester,
    ) async {
      final _FakeNotifications notifications = _FakeNotifications(_allRules())
        ..preview = const SendNowPreview(
          total: 1,
          recent: 0,
          noNumber: 0,
          canSend: true,
          sampleName: 'Bina Gurung',
          sampleBody: 'Hi Bina',
        );
      await _pump(tester, notifications);

      await _open(tester, 'visitor-follow');

      expect(_text('Send the visitor follow-up now'), findsOneWidget);
      expect(
        _text('Open visitors (new or contacted) who came in the last 30 days.'),
        findsOneWidget,
      );
      expect(_text('1 person will be texted'), findsOneWidget);
      expect(_text('1 visitor match'), findsOneWidget);
    });

    testWidgets('counts while it waits, then says what it found', (
      tester,
    ) async {
      final Completer<void> gate = Completer<void>();
      final _FakeNotifications notifications = _GatedNotifications(
        _allRules(),
        gate,
      );
      await _pump(tester, notifications);

      await tester.ensureVisible(_sendNow('birthday'));
      await tester.tap(_sendNow('birthday'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_text('Counting…'), findsOneWidget);
      expect(_sendButton(tester).onPressed, isNull);

      gate.complete();
      await tester.pumpAndSettle();
      expect(_text('Counting…'), findsNothing);
      expect(_text('8 people will be texted'), findsOneWidget);
    });

    testWidgets('offers the recent people back, and the count follows', (
      tester,
    ) async {
      final _FakeNotifications notifications = _FakeNotifications(_allRules());
      await _pump(tester, notifications);
      await _open(tester, 'dues');

      expect(
        _text('Include the 3 reminded in the last 3 days'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey<String>('send-now-recent')));
      await tester.pumpAndSettle();

      expect(_text('11 people will be texted'), findsOneWidget);
      expect(
        _text(
          '12 members match · 3 already got it in the last 3 days · '
          '1 with no usable number, left out',
        ),
        findsOneWidget,
      );
      expect(_text('Send to 11'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('send-now-send')));
      await tester.pumpAndSettle();

      expect(notifications.sendCalls, <(NotificationEvent, bool)>[
        (NotificationEvent.duesReminder, true),
      ]);
    });

    testWidgets('no recent people, no checkbox', (tester) async {
      final _FakeNotifications notifications = _FakeNotifications(_allRules())
        ..preview = const SendNowPreview(
          total: 4,
          recent: 0,
          noNumber: 0,
          canSend: true,
          sampleName: 'Ram Thapa',
          sampleBody: 'Hi Ram',
        );
      await _pump(tester, notifications);

      await _open(tester, 'dues');

      expect(
        find.byKey(const ValueKey<String>('send-now-recent')),
        findsNothing,
      );
    });

    testWidgets('sends what the owner chose, then closes and says so', (
      tester,
    ) async {
      final _FakeNotifications notifications = _FakeNotifications(_allRules());
      await _pump(tester, notifications);
      await _open(tester, 'renew-7');

      await tester.tap(find.byKey(const ValueKey<String>('send-now-send')));
      await tester.pumpAndSettle();

      expect(notifications.sendCalls, <(NotificationEvent, bool)>[
        (NotificationEvent.renewalReminder, false),
      ]);
      expect(
        _text(
          '8 queued. They go out over the next few minutes. '
          '1 had no usable number.',
        ),
        findsOneWidget,
      );
      expect(find.text('Send the renewal reminder now'), findsNothing);
    });

    testWidgets('a refused send stays open and says why', (tester) async {
      final _FakeNotifications notifications = _FakeNotifications(_allRules())
        ..sendError = mapError(
          const PostgrestException(
            message:
                'There is no SIM or SMS gateway set up yet, so nothing would go out',
            code: '23514',
          ),
        );
      await _pump(tester, notifications);
      await _open(tester, 'dues');

      await tester.tap(find.byKey(const ValueKey<String>('send-now-send')));
      await tester.pumpAndSettle();

      expect(
        _text(
          'There is no SIM or SMS gateway set up yet, so nothing would go out',
        ),
        findsOneWidget,
      );
      expect(_text('Send the dues reminder now'), findsOneWidget);
    });

    testWidgets('nobody to send to: the button is off', (tester) async {
      final _FakeNotifications notifications = _FakeNotifications(_allRules())
        ..preview = const SendNowPreview(
          total: 2,
          recent: 2,
          noNumber: 0,
          canSend: true,
        );
      await _pump(tester, notifications);

      await _open(tester, 'birthday');

      expect(_text('0 people will be texted'), findsOneWidget);
      expect(_text('Send to 0'), findsOneWidget);
      expect(_sendButton(tester).onPressed, isNull);
      // No one with a number, so no sample and nothing to try on one number.
      expect(
        find.byKey(const ValueKey<String>('send-now-sample')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('send-now-test-phone')),
        findsNothing,
      );
    });

    testWidgets('no SIM or gateway: says so and cannot send', (tester) async {
      final _FakeNotifications notifications = _FakeNotifications(_allRules())
        ..preview = const SendNowPreview(
          total: 5,
          recent: 0,
          noNumber: 0,
          canSend: false,
          sampleName: 'Ram Thapa',
          sampleBody: 'Hi Ram',
        );
      await _pump(tester, notifications);

      await _open(tester, 'dues');

      expect(
        _text('No SIM or SMS gateway is set up, so nothing would go out.'),
        findsOneWidget,
      );
      expect(_sendButton(tester).onPressed, isNull);
    });

    testWidgets('a count that fails is shown, and nothing can be sent', (
      tester,
    ) async {
      final _FakeNotifications notifications = _FakeNotifications(_allRules())
        ..previewError = mapError(
          const PostgrestException(
            message: 'Only an owner can send this by hand',
            code: '42501',
          ),
        );
      await _pump(tester, notifications);

      await _open(tester, 'dues');

      expect(_text('Only an owner can send this by hand.'), findsOneWidget);
      expect(_sendButton(tester).onPressed, isNull);
    });
  });

  group('unsaved changes on the row', () {
    testWidgets('are named: the send uses what is saved', (tester) async {
      await _pump(tester, _FakeNotifications(_allRules()));

      // Switch the dues reminder off on screen without saving.
      await tester.tap(find.byKey(const ValueKey<String>('rule-enabled-dues')));
      await tester.pump();
      await _open(tester, 'dues');

      expect(
        find.byKey(const ValueKey<String>('send-now-unsaved')),
        findsOneWidget,
      );
    });

    testWidgets('an untouched row says nothing', (tester) async {
      await _pump(tester, _FakeNotifications(_allRules()));

      await _open(tester, 'dues');

      expect(
        find.byKey(const ValueKey<String>('send-now-unsaved')),
        findsNothing,
      );
    });
  });

  group('try it on one number first', () {
    testWidgets('sends the sample, word for word, to that number only', (
      tester,
    ) async {
      final _FakeAnnouncements announcements = _FakeAnnouncements();
      await _pump(
        tester,
        _FakeNotifications(_allRules()),
        announcements: announcements,
      );
      await _open(tester, 'renew-7');

      await tester.enterText(
        find.byKey(const ValueKey<String>('send-now-test-phone')),
        '9800000000',
      );
      await tester.pump();
      final Finder send = find.byKey(
        const ValueKey<String>('send-now-test-send'),
      );
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();

      expect(announcements.testCalls, <(String, String)>[
        ('Hi Ram, your plan ends on 16 Sep 2026.', '9800000000'),
      ]);
      expect(
        _text('Test queued. It goes out within a minute.'),
        findsOneWidget,
      );
      // A test is not the send: the sheet stays for the real one.
      expect(_text('Send the renewal reminder now'), findsOneWidget);
    });

    testWidgets('waits for a number', (tester) async {
      await _pump(tester, _FakeNotifications(_allRules()));
      await _open(tester, 'renew-7');

      final OutlinedButton send = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey<String>('send-now-test-send')),
      );
      expect(send.onPressed, isNull);
    });
  });
}

class _GatedNotifications extends _FakeNotifications {
  _GatedNotifications(super.rules, this.gate);

  final Completer<void> gate;

  @override
  Future<SendNowPreview> previewSendNow(NotificationEvent event) async {
    await gate.future;
    return super.previewSendNow(event);
  }
}
