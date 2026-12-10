// "Send now": what the two RPCs answer and what is sent to them. Parity
// target: `SendNowPreview` / `SendNowResult` and `previewSendNow` /
// `sendNotificationNow` in `logfitness_saas/lib/db/notifications.ts`, and the
// result shapes in `20261208150000_send_now.sql`.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/send_now.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

void main() {
  group('kSendNowEvents', () {
    test('is the four messages the owner can send by hand', () {
      // `SEND_NOW_EVENTS` upstream, and the only four `send_now_candidates`
      // answers; any other event raises "cannot be sent by hand from here".
      expect(kSendNowEvents, <NotificationEvent>[
        NotificationEvent.renewalReminder,
        NotificationEvent.duesReminder,
        NotificationEvent.birthdayGreeting,
        NotificationEvent.visitorFollowUp,
      ]);
    });
  });

  group('SendNowPreview.fromJson', () {
    test('reads what send_now_preview returns', () {
      final SendNowPreview preview = SendNowPreview.fromJson(<String, dynamic>{
        'total': 12,
        'recent': 3,
        'no_number': 1,
        'can_send': true,
        'sample_name': 'Ram Thapa',
        'sample_body': 'Hi Ram, your plan ends on 16 Sep 2026.',
      });

      expect(preview.total, 12);
      expect(preview.recent, 3);
      expect(preview.noNumber, 1);
      expect(preview.canSend, isTrue);
      expect(preview.sampleName, 'Ram Thapa');
      expect(preview.sampleBody, 'Hi Ram, your plan ends on 16 Sep 2026.');
    });

    test('nobody to send to: no sample, nothing assumed', () {
      final SendNowPreview preview = SendNowPreview.fromJson(<String, dynamic>{
        'total': 0,
        'recent': 0,
        'no_number': 0,
        'can_send': false,
        'sample_name': null,
        'sample_body': null,
      });

      expect(preview.total, 0);
      expect(preview.canSend, isFalse);
      expect(preview.sampleName, isNull);
      expect(preview.sampleBody, isNull);
    });

    test('a missing key is zero or false, as the console reads it', () {
      final SendNowPreview preview = SendNowPreview.fromJson(
        const <String, dynamic>{},
      );

      expect(preview.total, 0);
      expect(preview.recent, 0);
      expect(preview.noNumber, 0);
      expect(preview.canSend, isFalse);
    });

    test('a count that arrives as a number string or a double still reads', () {
      // `Number(raw.total ?? 0)` upstream accepts both.
      final SendNowPreview preview = SendNowPreview.fromJson(<String, dynamic>{
        'total': '7',
        'recent': 2.0,
        'no_number': 0,
        'can_send': true,
      });

      expect(preview.total, 7);
      expect(preview.recent, 2);
    });
  });

  group('SendNowPreview.reach', () {
    SendNowPreview preview({
      int total = 12,
      int recent = 3,
      int noNumber = 1,
    }) => SendNowPreview(
      total: total,
      recent: recent,
      noNumber: noNumber,
      canSend: true,
    );

    test('leaves out the recent and the no-number', () {
      expect(preview().reach(includeRecent: false), 8);
    });

    test('including the recent adds them back, but never the no-number', () {
      expect(preview().reach(includeRecent: true), 11);
    });

    test('never goes below zero', () {
      expect(
        preview(total: 2, recent: 2, noNumber: 2).reach(includeRecent: false),
        0,
      );
    });
  });

  group('SendNowResult.fromJson', () {
    test('reads send_notification_now', () {
      final SendNowResult result = SendNowResult.fromJson(<String, dynamic>{
        'queued': 8,
        'no_number': 1,
        'skipped_recent': 3,
      });

      expect(result.queued, 8);
      expect(result.noNumber, 1);
      expect(result.skippedRecent, 3);
    });

    test('a missing key is zero', () {
      final SendNowResult result = SendNowResult.fromJson(
        const <String, dynamic>{},
      );

      expect(result.queued, 0);
      expect(result.noNumber, 0);
      expect(result.skippedRecent, 0);
    });
  });

  group('what is sent', () {
    test('send_now_preview takes only p_event', () {
      expect(
        sendNowPreviewParams(NotificationEvent.duesReminder),
        <String, dynamic>{'p_event': 'dues_reminder'},
      );
    });

    test('send_notification_now takes p_event and p_include_recent', () {
      expect(
        sendNotificationNowParams(
          NotificationEvent.visitorFollowUp,
          includeRecent: true,
        ),
        <String, dynamic>{
          'p_event': 'visitor_follow_up',
          'p_include_recent': true,
        },
      );
      // Sent explicitly when false too: the default is false, but the owner's
      // choice should be on the wire, not inferred.
      expect(
        sendNotificationNowParams(NotificationEvent.birthdayGreeting),
        <String, dynamic>{
          'p_event': 'birthday_greeting',
          'p_include_recent': false,
        },
      );
    });
  });
}
