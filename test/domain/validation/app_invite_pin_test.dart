// The `{{pin}}` rule, pinned case by case.
//
// `appInvitePinOk` mirrors both the console's function and Postgres's
// `app_invite_pin_ok()`; the cases below are the ones that decide whether the
// six digits of a PIN can be scrubbed out of what staff read. Getting one wrong
// the permissive way leaks a PIN; the strict way refuses wording the database
// would have taken.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/app_invite_pin.dart';

void main() {
  group('appInvitePinOk', () {
    test('accepts the token on its own, with spaces around it', () {
      expect(appInvitePinOk('Sign in with PIN {{pin}} today'), isTrue);
    });

    test('accepts the token at the start and at the end', () {
      expect(appInvitePinOk('{{pin}} is your PIN'), isTrue);
      expect(appInvitePinOk('Your PIN is {{pin}}'), isTrue);
      expect(appInvitePinOk('{{pin}}'), isTrue);
    });

    test(
      'accepts the closing punctuation the database allows, then a space',
      () {
        for (final String mark in <String>['.', ',', '!', ';', ':', ')']) {
          expect(
            appInvitePinOk('PIN {{pin}}$mark Keep it private.'),
            isTrue,
            reason: 'a "$mark" and a space after {{pin}}',
          );
          expect(
            appInvitePinOk('PIN {{pin}}$mark'),
            isTrue,
            reason: 'a "$mark" at the very end',
          );
        }
      },
    );

    test('refuses a text with no token at all', () {
      expect(appInvitePinOk('Download the app and sign in.'), isFalse);
      expect(appInvitePinOk(''), isFalse);
    });

    test('refuses a letter, digit or placeholder touching it before', () {
      expect(appInvitePinOk('PIN{{pin}}'), isFalse);
      expect(appInvitePinOk('PIN:{{pin}}'), isFalse);
      expect(appInvitePinOk('7{{pin}} done'), isFalse);
      expect(appInvitePinOk('{{login_id}}{{pin}}'), isFalse);
    });

    test('refuses a letter, digit or placeholder touching it after', () {
      expect(appInvitePinOk('PIN {{pin}}x'), isFalse);
      expect(appInvitePinOk('PIN {{pin}}7'), isFalse);
      expect(appInvitePinOk('PIN {{pin}}{{app_link}}'), isFalse);
    });

    test('refuses punctuation glued to what follows it', () {
      // `{{pin}}.com` or `{{pin}},x` is how a PIN ends up inside an address.
      expect(appInvitePinOk('Go to {{pin}}.example.com'), isFalse);
      expect(appInvitePinOk('PIN {{pin}},x'), isFalse);
    });

    test('refuses when any one use of the token breaks the rule', () {
      expect(appInvitePinOk('PIN {{pin}} and again x{{pin}}'), isFalse);
    });
  });

  group('invite events', () {
    test('are exactly the three editable invite wordings', () {
      expect(kAppInviteEvents, <NotificationEvent>[
        NotificationEvent.appInvite,
        NotificationEvent.appInviteIos,
        NotificationEvent.appInviteAndroid,
      ]);
      expect(isAppInviteEvent(NotificationEvent.appInviteIos), isTrue);
      // `pin_reset` carries a PIN too, but the database writes its body.
      expect(isAppInviteEvent(NotificationEvent.pinReset), isFalse);
      expect(isAppInviteEvent(NotificationEvent.duesReminder), isFalse);
    });

    test('{{pin}} is among the placeholders on offer', () {
      expect(kAppInvitePlaceholders, contains('pin'));
      expect(kAppInvitePlaceholders.first, 'first_name');
    });
  });
}
