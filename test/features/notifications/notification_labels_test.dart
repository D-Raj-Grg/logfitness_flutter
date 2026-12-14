// The words the delivery log uses for a reason and a gateway.
//
// Copied from the console (`lib/notifications/labels.ts` and
// `components/notifications/notifications-table.tsx`), so these assertions are
// the proof that a manager reading the console and a desk reading the phone
// are talking about the same row -- and that a value this build cannot name
// reads "Other" rather than throwing or showing a raw wire string.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';

void main() {
  group('notificationEventLabel', () {
    test('the PIN and invite events read as the console words them', () {
      expect(
        notificationEventLabel(NotificationEvent.pinReset),
        'App PIN reset',
      );
      expect(notificationEventLabel(NotificationEvent.appInvite), 'App invite');
      expect(
        notificationEventLabel(NotificationEvent.appInviteIos),
        'App invite — iPhone link',
      );
      expect(
        notificationEventLabel(NotificationEvent.appInviteAndroid),
        'App invite — Android link',
      );
    });

    test('an event this build cannot name reads Other', () {
      expect(notificationEventLabel(NotificationEvent.unknown), 'Other');
    });

    test('every selectable event has a real label, never the fallback', () {
      for (final NotificationEvent event in NotificationEvent.selectable) {
        final String label = notificationEventLabel(event);
        expect(label, isNotEmpty, reason: event.wire);
        expect(label, isNot('Other'), reason: event.wire);
      }
    });
  });

  group('notificationEventShort', () {
    test('the PIN and invite events keep the console\'s one wording', () {
      // The console has no shorter form for these: its table uses the same
      // sentence a filter does.
      expect(
        notificationEventShort(NotificationEvent.pinReset),
        'App PIN reset',
      );
      expect(notificationEventShort(NotificationEvent.appInvite), 'App invite');
      expect(
        notificationEventShort(NotificationEvent.appInviteIos),
        'App invite — iPhone link',
      );
      expect(
        notificationEventShort(NotificationEvent.appInviteAndroid),
        'App invite — Android link',
      );
    });

    test('an event this build cannot name reads Other', () {
      expect(notificationEventShort(NotificationEvent.unknown), 'Other');
    });

    test('every selectable event has a real short form', () {
      for (final NotificationEvent event in NotificationEvent.selectable) {
        final String label = notificationEventShort(event);
        expect(label, isNotEmpty, reason: event.wire);
        expect(label, isNot('Other'), reason: event.wire);
      }
    });
  });

  group('notificationGatewayLabel', () {
    test('a gym phone\'s SIM reads as the console words it', () {
      expect(
        notificationGatewayLabel(NotificationProviderKind.deviceSim),
        'SIM (on device)',
      );
    });

    test('a gateway this build cannot name reads Other', () {
      expect(
        notificationGatewayLabel(NotificationProviderKind.unknown),
        'Other',
      );
    });
  });

  group('what the desk may send by hand', () {
    // The new events are written by the server (a PIN reset, an invite); a
    // person never picks one from a composer, and the database would refuse it.
    const List<NotificationEvent> serverOnly = <NotificationEvent>[
      NotificationEvent.pinReset,
      NotificationEvent.appInvite,
      NotificationEvent.appInviteIos,
      NotificationEvent.appInviteAndroid,
      NotificationEvent.unknown,
    ];

    test('no manual list offers a server-generated event or unknown', () {
      for (final NotificationEvent event in serverOnly) {
        expect(kManualMemberEvents, isNot(contains(event)), reason: event.wire);
        expect(
          kManualVisitorEvents,
          isNot(contains(event)),
          reason: event.wire,
        );
      }
    });
  });

  group('which wordings an owner may edit', () {
    test('follows the console: the three invites yes, pin_reset no', () {
      // The console's EDITABLE_EVENTS carries the three invite wordings.
      // `pin_reset` is not a template: the database writes its body.
      expect(
        kEditableTemplateEvents,
        containsAll(<NotificationEvent>[
          NotificationEvent.appInvite,
          NotificationEvent.appInviteIos,
          NotificationEvent.appInviteAndroid,
        ]),
      );
      expect(
        kEditableTemplateEvents,
        isNot(contains(NotificationEvent.pinReset)),
      );
    });

    test('unknown is never offered for editing', () {
      expect(
        kEditableTemplateEvents,
        isNot(contains(NotificationEvent.unknown)),
      );
    });
  });
}
