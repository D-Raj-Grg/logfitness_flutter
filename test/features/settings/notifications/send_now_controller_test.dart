// The "Send now" controller, against fake repositories -- no network.
//
// What is worth pinning: the sentences are the console's, a refusal reads as
// the database's own words rather than a generic one, a double press is one
// send, and the four messages the database can answer are the only ones the
// controller will ask about.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/announcements/announcements_repository.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/send_now.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/settings/notifications/send_now_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeNotifications implements NotificationsRepository {
  SendNowPreview preview = const SendNowPreview(
    total: 5,
    recent: 1,
    noNumber: 0,
    canSend: true,
    sampleName: 'Ram Thapa',
    sampleBody: 'Hi Ram',
  );
  SendNowResult result = const SendNowResult(
    queued: 4,
    noNumber: 0,
    skippedRecent: 1,
  );
  Object? error;

  /// Holds the send until the test completes it.
  Completer<void>? gate;

  final List<NotificationEvent> previewCalls = <NotificationEvent>[];
  final List<(NotificationEvent, bool)> sendCalls =
      <(NotificationEvent, bool)>[];

  @override
  Future<SendNowPreview> previewSendNow(NotificationEvent event) async {
    previewCalls.add(event);
    if (error != null) throw error!;
    return preview;
  }

  @override
  Future<SendNowResult> sendNotificationNow(
    NotificationEvent event, {
    bool includeRecent = false,
  }) async {
    sendCalls.add((event, includeRecent));
    await gate?.future;
    if (error != null) throw error!;
    return result;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class FakeAnnouncements implements AnnouncementsRepository {
  final List<(String, String)> testCalls = <(String, String)>[];
  Object? error;

  @override
  Future<String> sendAnnouncementTest({
    required String body,
    required String to,
    String? title,
    NotificationChannel channel = NotificationChannel.sms,
  }) async {
    if (error != null) throw error!;
    testCalls.add((body, to));
    return 'msg-1';
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

({
  ProviderContainer container,
  FakeNotifications notifications,
  FakeAnnouncements announcements,
})
_harness() {
  final FakeNotifications notifications = FakeNotifications();
  final FakeAnnouncements announcements = FakeAnnouncements();
  final ProviderContainer container = ProviderContainer(
    overrides: [
      notificationsRepositoryProvider.overrideWithValue(notifications),
      announcementsRepositoryProvider.overrideWithValue(announcements),
    ],
  );
  addTearDown(container.dispose);
  // Listened to, so the notifier is not disposed at the first await.
  container.listen(sendNowControllerProvider, (_, _) {});
  return (
    container: container,
    notifications: notifications,
    announcements: announcements,
  );
}

SendNowController _controller(ProviderContainer container) =>
    container.read(sendNowControllerProvider.notifier);

void main() {
  group('loadPreview', () {
    test('returns what the database counted', () async {
      final h = _harness();

      final SendNowPreviewResult result = await _controller(
        h.container,
      ).loadPreview(NotificationEvent.renewalReminder);

      expect(result, isA<SendNowPreviewLoaded>());
      expect((result as SendNowPreviewLoaded).preview.total, 5);
      expect(h.notifications.previewCalls, <NotificationEvent>[
        NotificationEvent.renewalReminder,
      ]);
    });

    test(
      'a message that cannot be sent by hand is never asked about',
      () async {
        final h = _harness();

        final SendNowPreviewResult result = await _controller(
          h.container,
        ).loadPreview(NotificationEvent.paymentReceived);

        expect(
          (result as SendNowPreviewFailed).failure.message,
          'Unknown message.',
        );
        expect(h.notifications.previewCalls, isEmpty);
      },
    );

    test('a refusal reads as the sentence the database raises', () async {
      final h = _harness();
      h.notifications.error = mapError(
        const PostgrestException(
          message: 'Only an owner can send this by hand',
          code: '42501',
        ),
      );

      final SendNowPreviewResult result = await _controller(
        h.container,
      ).loadPreview(NotificationEvent.duesReminder);

      final AppFailure failure = (result as SendNowPreviewFailed).failure;
      expect(failure.message, 'Only an owner can send this by hand.');
      expect(failure.isRefusal, isTrue);
    });
  });

  group('send', () {
    test('says how many were queued, in the console\'s words', () async {
      final h = _harness();

      final SendNowActionResult result = await _controller(
        h.container,
      ).send(NotificationEvent.renewalReminder, includeRecent: false);

      expect(result, isA<SendNowQueued>());
      expect(
        (result as SendNowQueued).message,
        '4 queued. They go out over the next few minutes.',
      );
      expect(h.notifications.sendCalls, <(NotificationEvent, bool)>[
        (NotificationEvent.renewalReminder, false),
      ]);
    });

    test('adds how many had no usable number', () async {
      final h = _harness();
      h.notifications.result = const SendNowResult(
        queued: 9,
        noNumber: 2,
        skippedRecent: 0,
      );

      final SendNowActionResult result = await _controller(
        h.container,
      ).send(NotificationEvent.duesReminder, includeRecent: true);

      expect(
        (result as SendNowQueued).message,
        '9 queued. They go out over the next few minutes. '
        '2 had no usable number.',
      );
      expect(h.notifications.sendCalls.single.$2, isTrue);
    });

    test('no gateway is the database\'s own sentence, verbatim', () async {
      final h = _harness();
      h.notifications.error = mapError(
        const PostgrestException(
          message:
              'There is no SIM or SMS gateway set up yet, so nothing would go out',
          code: '23514',
        ),
      );

      final SendNowActionResult result = await _controller(
        h.container,
      ).send(NotificationEvent.birthdayGreeting, includeRecent: false);

      expect(
        (result as SendNowActionFailed).failure.message,
        'There is no SIM or SMS gateway set up yet, so nothing would go out',
      );
    });

    test('a refusal is "Only an owner can send this by hand."', () async {
      final h = _harness();
      h.notifications.error = mapError(
        const PostgrestException(
          message: 'Only an owner can send this by hand',
          code: '42501',
        ),
      );

      final SendNowActionResult result = await _controller(
        h.container,
      ).send(NotificationEvent.visitorFollowUp, includeRecent: false);

      final AppFailure failure = (result as SendNowActionFailed).failure;
      expect(failure.message, 'Only an owner can send this by hand.');
      expect(failure.isRefusal, isTrue);
    });

    test('a message that cannot be sent by hand is never queued', () async {
      final h = _harness();

      final SendNowActionResult result = await _controller(
        h.container,
      ).send(NotificationEvent.memberWelcome, includeRecent: false);

      expect(
        (result as SendNowActionFailed).failure.message,
        'Unknown message.',
      );
      expect(h.notifications.sendCalls, isEmpty);
    });

    test(
      'a second press while the first is in flight is not a second send',
      () async {
        final h = _harness();
        h.notifications.gate = Completer<void>();

        final Future<SendNowActionResult> first = _controller(
          h.container,
        ).send(NotificationEvent.renewalReminder, includeRecent: false);
        await Future<void>.delayed(Duration.zero);
        final SendNowActionResult second = await _controller(
          h.container,
        ).send(NotificationEvent.renewalReminder, includeRecent: false);

        expect(second, isA<SendNowActionFailed>());
        expect(h.notifications.sendCalls, hasLength(1));

        h.notifications.gate!.complete();
        expect(await first, isA<SendNowQueued>());
        expect(h.container.read(sendNowControllerProvider), isFalse);
      },
    );
  });

  group('sendTest', () {
    test('sends the sample, word for word, to one number', () async {
      final h = _harness();

      final SendNowActionResult result = await _controller(
        h.container,
      ).sendTest(body: '  Hi Ram  ', to: ' 9800000000 ');

      expect(
        (result as SendNowTestQueued).message,
        'Test queued. It goes out within a minute.',
      );
      expect(h.announcements.testCalls, <(String, String)>[
        ('Hi Ram', '9800000000'),
      ]);
    });

    test(
      'nothing to send and no number are refused before the round trip',
      () async {
        final h = _harness();

        final SendNowActionResult noBody = await _controller(
          h.container,
        ).sendTest(body: '  ', to: '9800000000');
        final SendNowActionResult noNumber = await _controller(
          h.container,
        ).sendTest(body: 'Hi', to: '98');

        expect(
          (noBody as SendNowActionFailed).failure.message,
          'Nothing to send yet.',
        );
        expect(
          (noNumber as SendNowActionFailed).failure.message,
          'Which number?',
        );
        expect(h.announcements.testCalls, isEmpty);
      },
    );

    test('the database\'s refusal of a test is shown as written', () async {
      final h = _harness();
      h.announcements.error = mapError(
        const PostgrestException(
          message: 'That test has just been sent. Give it a minute.',
          code: '23505',
        ),
      );

      final SendNowActionResult result = await _controller(
        h.container,
      ).sendTest(body: 'Hi', to: '9800000000');

      expect(
        (result as SendNowActionFailed).failure.message,
        'That test has just been sent. Give it a minute.',
      );
    });

    test('a permission refusal of a test keeps its own sentence, not the '
        'owner-only one', () async {
      // The test goes through `send_announcement_test`, whose gate is not
      // "owner only", so rewriting its 42501 as "Only an owner can send this
      // by hand." would say something the database never did.
      const PostgrestException refusal = PostgrestException(
        message: 'You cannot send announcements',
        code: '42501',
      );
      final h = _harness();
      h.announcements.error = refusal;

      final SendNowActionResult result = await _controller(
        h.container,
      ).sendTest(body: 'Hi', to: '9800000000');

      final AppFailure failure = (result as SendNowActionFailed).failure;
      expect(failure.isRefusal, isTrue);
      expect(failure.message, mapError(refusal).message);
      expect(failure.message, isNot('Only an owner can send this by hand.'));
      // And the controller is free again for the next press.
      expect(h.container.read(sendNowControllerProvider), isFalse);
    });
  });
}
