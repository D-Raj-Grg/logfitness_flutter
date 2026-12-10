// "Send now" in the wording editor of Settings -> Notifications: who gets a
// button, what the sheet says before anything goes out, and what it does when
// the owner presses Send. It sits beside "Save wording", one per event, as on
// the console.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/announcements/announcements_repository.dart';
import 'package:logfitness_flutter/data/notifications/notification_template.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/send_now.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/settings/notifications/template_editor.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeNotifications implements NotificationsRepository {
  /// What the wording box starts with (the saved wording).
  String savedBody = 'Hi {{member_name}}.';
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

  /// Holds a send until the test completes it.
  Completer<void>? sendGate;
  final List<NotificationEvent> previewCalls = <NotificationEvent>[];
  final List<(NotificationEvent, bool)> sendCalls =
      <(NotificationEvent, bool)>[];

  @override
  Future<NotificationTemplatePreview?> previewNotificationTemplate(
    String orgId,
    NotificationEvent event,
    NotificationChannel channel,
    String locale,
  ) async => NotificationTemplatePreview(
    templateId: null,
    subject: null,
    body: savedBody,
  );

  @override
  Future<String> orgNotificationLocale(String orgId) async => 'en';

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
    await sendGate?.future;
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
        claimsProvider.overrideWithValue(
          const AppClaims(
            orgId: 'org-1',
            branchIds: <String>['branch-1'],
            staffRole: StaffRole.owner,
            staffId: 'staff-1',
          ),
        ),
        staffCapabilitiesProvider.overrideWithValue(
          owner
              ? const <StaffCapability>{StaffCapability.configureNotifications}
              : const <StaffCapability>{},
        ),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(child: TemplateEditor()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // The editors are collapsed rows; open them all.
  for (final NotificationEvent event in kEditableTemplateEvents) {
    final Finder tile = find.byKey(
      ValueKey<String>('template-tile-${event.wire}'),
    );
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: tile, matching: find.byType(ListTile)).first,
    );
    await tester.pumpAndSettle();
  }
}

Finder _sendNow(NotificationEvent event) =>
    find.byKey(ValueKey<String>('template-send-now-${event.wire}'));

Future<void> _open(WidgetTester tester, NotificationEvent event) async {
  await tester.ensureVisible(_sendNow(event));
  await tester.tap(_sendNow(event));
  await tester.pumpAndSettle();
}

Finder _text(String text) => find.text(text);

FilledButton _sendButton(WidgetTester tester) => tester.widget<FilledButton>(
  find.byWidgetPredicate(
    (Widget w) => w.key == const ValueKey<String>('send-now-send'),
  ),
);

void main() {
  group('who gets a button', () {
    testWidgets('an owner: one per message, beside Save wording', (
      tester,
    ) async {
      await _pump(tester, _FakeNotifications());

      for (final NotificationEvent event in kSendNowEvents) {
        expect(_sendNow(event), findsOneWidget, reason: event.wire);
      }
      // The same row as Save wording, not somewhere else on the screen.
      final Finder save = find.byKey(
        const ValueKey<String>('template-save-dues_reminder'),
      );
      final Finder send = _sendNow(NotificationEvent.duesReminder);
      await tester.ensureVisible(send);
      expect(
        (tester.getCenter(send).dy - tester.getCenter(save).dy).abs(),
        lessThan(60),
      );
    });

    testWidgets('the messages that fire on their own have none', (
      tester,
    ) async {
      await _pump(tester, _FakeNotifications());

      for (final NotificationEvent event in <NotificationEvent>[
        NotificationEvent.visitorWelcome,
        NotificationEvent.memberWelcome,
        NotificationEvent.paymentReceived,
        NotificationEvent.duesCleared,
        NotificationEvent.membershipRenewed,
        NotificationEvent.appInvite,
        NotificationEvent.appInviteIos,
        NotificationEvent.appInviteAndroid,
      ]) {
        expect(_sendNow(event), findsNothing, reason: event.wire);
      }
      // The wording boxes are all still there; only the button is not.
      expect(
        find.byKey(const ValueKey<String>('template-body-visitor_welcome')),
        findsOneWidget,
      );
    });

    testWidgets('anyone else is not offered it', (tester) async {
      await _pump(tester, _FakeNotifications(), owner: false);

      expect(find.text('Send now'), findsNothing);
      // They can still edit the wording; only the mass send is owner only.
      expect(
        find.byKey(const ValueKey<String>('template-save-dues_reminder')),
        findsOneWidget,
      );
    });

    testWidgets('opening it counts for that message and sends nothing', (
      tester,
    ) async {
      final _FakeNotifications notifications = _FakeNotifications();
      await _pump(tester, notifications);

      await _open(tester, NotificationEvent.duesReminder);

      expect(notifications.previewCalls, <NotificationEvent>[
        NotificationEvent.duesReminder,
      ]);
      expect(notifications.sendCalls, isEmpty);
    });
  });

  group('the sheet', () {
    testWidgets('says who it goes to and who would be texted', (tester) async {
      await _pump(tester, _FakeNotifications());

      await _open(tester, NotificationEvent.duesReminder);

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
      await _pump(tester, _FakeNotifications());

      await _open(tester, NotificationEvent.renewalReminder);

      expect(_text('Ram Thapa would read'), findsOneWidget);
      expect(_text('Hi Ram, your plan ends on 16 Sep 2026.'), findsOneWidget);
    });

    testWidgets('each message names who it is for, visitors as visitors', (
      tester,
    ) async {
      final _FakeNotifications notifications = _FakeNotifications()
        ..preview = const SendNowPreview(
          total: 1,
          recent: 0,
          noNumber: 0,
          canSend: true,
          sampleName: 'Bina Gurung',
          sampleBody: 'Hi Bina',
        );
      await _pump(tester, notifications);

      await _open(tester, NotificationEvent.visitorFollowUp);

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
      final _FakeNotifications notifications = _GatedNotifications(gate);
      await _pump(tester, notifications);

      await tester.ensureVisible(_sendNow(NotificationEvent.birthdayGreeting));
      await tester.tap(_sendNow(NotificationEvent.birthdayGreeting));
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
      final _FakeNotifications notifications = _FakeNotifications();
      await _pump(tester, notifications);
      await _open(tester, NotificationEvent.duesReminder);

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
      final _FakeNotifications notifications = _FakeNotifications()
        ..preview = const SendNowPreview(
          total: 4,
          recent: 0,
          noNumber: 0,
          canSend: true,
          sampleName: 'Ram Thapa',
          sampleBody: 'Hi Ram',
        );
      await _pump(tester, notifications);

      await _open(tester, NotificationEvent.duesReminder);

      expect(
        find.byKey(const ValueKey<String>('send-now-recent')),
        findsNothing,
      );
    });

    testWidgets('sends what the owner chose, then closes and says so', (
      tester,
    ) async {
      final _FakeNotifications notifications = _FakeNotifications();
      await _pump(tester, notifications);
      await _open(tester, NotificationEvent.renewalReminder);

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
      final _FakeNotifications notifications = _FakeNotifications()
        ..sendError = mapError(
          const PostgrestException(
            message:
                'There is no SIM or SMS gateway set up yet, so nothing would go out',
            code: '23514',
          ),
        );
      await _pump(tester, notifications);
      await _open(tester, NotificationEvent.duesReminder);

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
      final _FakeNotifications notifications = _FakeNotifications()
        ..preview = const SendNowPreview(
          total: 2,
          recent: 2,
          noNumber: 0,
          canSend: true,
        );
      await _pump(tester, notifications);

      await _open(tester, NotificationEvent.birthdayGreeting);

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
      final _FakeNotifications notifications = _FakeNotifications()
        ..preview = const SendNowPreview(
          total: 5,
          recent: 0,
          noNumber: 0,
          canSend: false,
          sampleName: 'Ram Thapa',
          sampleBody: 'Hi Ram',
        );
      await _pump(tester, notifications);

      await _open(tester, NotificationEvent.duesReminder);

      expect(
        _text('No SIM or SMS gateway is set up, so nothing would go out.'),
        findsOneWidget,
      );
      expect(_sendButton(tester).onPressed, isNull);
    });

    testWidgets('a count that fails is shown, and nothing can be sent', (
      tester,
    ) async {
      final _FakeNotifications notifications = _FakeNotifications()
        ..previewError = mapError(
          const PostgrestException(
            message: 'Only an owner can send this by hand',
            code: '42501',
          ),
        );
      await _pump(tester, notifications);

      await _open(tester, NotificationEvent.duesReminder);

      expect(_text('Only an owner can send this by hand.'), findsOneWidget);
      expect(_sendButton(tester).onPressed, isNull);
    });
  });

  group('while the send is in flight', () {
    testWidgets('going back is held until it answers', (tester) async {
      final Completer<void> gate = Completer<void>();
      final _FakeNotifications notifications = _FakeNotifications()
        ..sendGate = gate;
      await _pump(tester, notifications);
      await _open(tester, NotificationEvent.duesReminder);

      await tester.tap(find.byKey(const ValueKey<String>('send-now-send')));
      await tester.pump();
      expect(_text('Queueing…'), findsOneWidget);

      // The back gesture: a maybePop is refused while it is out.
      final NavigatorState navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      await navigator.maybePop();
      await tester.pumpAndSettle();
      expect(_text('Send the dues reminder now'), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(_text('Send the dues reminder now'), findsNothing);
      expect(
        _text(
          '8 queued. They go out over the next few minutes. '
          '1 had no usable number.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a sheet that is gone anyway still reports the send', (
      tester,
    ) async {
      final Completer<void> gate = Completer<void>();
      final _FakeNotifications notifications = _FakeNotifications()
        ..sendGate = gate;
      await _pump(tester, notifications);
      await _open(tester, NotificationEvent.duesReminder);

      await tester.tap(find.byKey(const ValueKey<String>('send-now-send')));
      await tester.pump();
      // Removed from under it (a route popped by something else), not by the
      // back gesture the sheet itself refuses.
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      expect(_text('Send the dues reminder now'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();

      // The send went through, so it is said, not swallowed.
      expect(notifications.sendCalls, hasLength(1));
      expect(
        _text(
          '8 queued. They go out over the next few minutes. '
          '1 had no usable number.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'a sheet swiped shut mid-send does not take the screen with it',
      (tester) async {
        final Completer<void> gate = Completer<void>();
        final _FakeNotifications notifications = _FakeNotifications()
          ..sendGate = gate;
        await _pump(tester, notifications);
        await _open(tester, NotificationEvent.duesReminder);

        await tester.tap(find.byKey(const ValueKey<String>('send-now-send')));
        await tester.pump();
        // A swipe down closes a modal sheet with `pop`, which `PopScope` does
        // not hold. The answer lands while the sheet is still sliding away.
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        expect(_text('Send the dues reminder now'), findsOneWidget);
        gate.complete();
        await tester.pumpAndSettle();

        expect(_text('Send the dues reminder now'), findsNothing);
        expect(find.byType(TemplateEditor), findsOneWidget);
        expect(
          _text(
            '8 queued. They go out over the next few minutes. '
            '1 had no usable number.',
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('unsaved wording', () {
    testWidgets('is named: the send uses the saved wording', (tester) async {
      await _pump(tester, _FakeNotifications());

      // Reword the dues reminder on screen without saving.
      await tester.enterText(
        find.byKey(const ValueKey<String>('template-body-dues_reminder')),
        'Hi {{member_name}}, you owe {{amount_due}}.',
      );
      await tester.pump();
      await _open(tester, NotificationEvent.duesReminder);

      expect(
        find.byKey(const ValueKey<String>('send-now-unsaved')),
        findsOneWidget,
      );
      expect(
        _text(
          'The wording box has unsaved changes. This sends the saved wording; '
          'save first if you want the new one.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('untouched wording says nothing', (tester) async {
      await _pump(tester, _FakeNotifications());

      await _open(tester, NotificationEvent.duesReminder);

      expect(
        find.byKey(const ValueKey<String>('send-now-unsaved')),
        findsNothing,
      );
    });

    testWidgets('typing in a different message does not flag this one', (
      tester,
    ) async {
      await _pump(tester, _FakeNotifications());

      await tester.enterText(
        find.byKey(const ValueKey<String>('template-body-birthday_greeting')),
        'Happy birthday!',
      );
      await tester.pump();
      await _open(tester, NotificationEvent.duesReminder);

      expect(
        find.byKey(const ValueKey<String>('send-now-unsaved')),
        findsNothing,
      );
    });

    testWidgets('putting the saved words back clears it', (tester) async {
      final _FakeNotifications notifications = _FakeNotifications();
      await _pump(tester, notifications);

      final Finder box = find.byKey(
        const ValueKey<String>('template-body-dues_reminder'),
      );
      await tester.enterText(box, 'something else');
      await tester.pump();
      await tester.enterText(box, notifications.savedBody);
      await tester.pump();
      await _open(tester, NotificationEvent.duesReminder);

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
      await _pump(tester, _FakeNotifications(), announcements: announcements);
      await _open(tester, NotificationEvent.renewalReminder);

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
      await _pump(tester, _FakeNotifications());
      await _open(tester, NotificationEvent.renewalReminder);

      final OutlinedButton send = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey<String>('send-now-test-send')),
      );
      expect(send.onPressed, isNull);
    });
  });
}

class _GatedNotifications extends _FakeNotifications {
  _GatedNotifications(this.gate);

  final Completer<void> gate;

  @override
  Future<SendNowPreview> previewSendNow(NotificationEvent event) async {
    await gate.future;
    return super.previewSendNow(event);
  }
}
