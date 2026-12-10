import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

void main() {
  group('MemberStatus', () {
    test('round-trips every wire value', () {
      for (final value in [
        'active',
        'expired',
        'frozen',
        'left',
      ]) {
        expect(MemberStatus.fromDb(value).toDb(), value);
      }
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => MemberStatus.fromDb('bogus'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  group('MemberGender', () {
    test('round-trips every wire value', () {
      for (final value in ['male', 'female', 'other']) {
        expect(MemberGender.fromDb(value).toDb(), value);
      }
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => MemberGender.fromDb('bogus'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  group('PlanType', () {
    test('round-trips every wire value', () {
      for (final value in ['time', 'session_pack']) {
        expect(PlanType.fromDb(value).toDb(), value);
      }
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => PlanType.fromDb('bogus'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  group('MembershipStatus', () {
    test('round-trips every wire value', () {
      for (final value in [
        'upcoming',
        'active',
        'frozen',
        'expired',
        'cancelled',
      ]) {
        expect(MembershipStatus.fromDb(value).toDb(), value);
      }
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => MembershipStatus.fromDb('bogus'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  group('PaymentMethod', () {
    test('round-trips every wire value', () {
      for (final value in [
        'cash',
        'esewa',
        'khalti',
        'fonepay',
        'bank',
        'card',
      ]) {
        expect(PaymentMethod.fromDb(value).toDb(), value);
      }
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => PaymentMethod.fromDb('bogus'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  group('PaymentKind', () {
    test('round-trips every wire value', () {
      // `reversal` was missing here until 2026-09-09, and this list is why it
      // survived: the test asserted the values the enum happened to have
      // rather than the values `public.payment_kind` actually declares. A
      // list written from the migration is the point of the test.
      for (final value in ['payment', 'refund', 'reversal']) {
        expect(PaymentKind.fromDb(value).toDb(), value);
      }
    });

    test('covers the whole Postgres enum, with nothing left over', () {
      expect(
        PaymentKind.values.map((e) => e.wire).toSet(),
        <String>{'payment', 'refund', 'reversal'},
      );
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => PaymentKind.fromDb('bogus'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  group('InvoiceStatus', () {
    test('round-trips every wire value', () {
      for (final value in ['unpaid', 'partial', 'paid', 'void']) {
        expect(InvoiceStatus.fromDb(value).toDb(), value);
      }
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => InvoiceStatus.fromDb('bogus'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  group('StaffRole', () {
    test('round-trips every wire value', () {
      for (final value in ['owner', 'manager', 'front_desk', 'trainer']) {
        expect(StaffRole.fromDb(value).toDb(), value);
      }
    });

    test('maps StaffRole.frontDesk to front_desk', () {
      expect(StaffRole.frontDesk.wire, 'front_desk');
      expect(StaffRole.fromDb('front_desk'), StaffRole.frontDesk);
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => StaffRole.fromDb('bogus'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  // --- the notification enums (2026-09-12) ---------------------------------
  //
  // Each value set is spelled out literally rather than derived from
  // `.values`, because a test written off the enum it is testing cannot
  // notice a value that was never added. These lists are transcribed from the
  // Postgres types in
  // `logfitness_saas/supabase/migrations/20260909140000_notification_schema.sql`
  // and the two migrations that grew them.

  group('NotificationChannel', () {
    test('round-trips every wire value', () {
      for (final value in ['sms', 'viber', 'email']) {
        expect(NotificationChannel.fromDb(value).toDb(), value);
      }
    });

    test('carries exactly the values notification_channel has', () {
      expect(
        NotificationChannel.values.map((e) => e.wire).toList(),
        ['sms', 'viber', 'email'],
      );
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => NotificationChannel.fromDb('whatsapp'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  group('NotificationEvent', () {
    // The 17 values `notification_event` carries in the database. `unknown` is
    // this app's own: the stand-in for a value a newer server writes that this
    // build has never heard of (PLANNING.md §5, the one deliberate exception).
    const List<String> dbValues = <String>[
      'renewal_reminder',
      'dues_reminder',
      'birthday_greeting',
      'staff_invite',
      'test_message',
      'custom_message',
      'visitor_welcome',
      'visitor_follow_up',
      'announcement',
      'member_welcome',
      'payment_received',
      'dues_cleared',
      'membership_renewed',
      'pin_reset',
      'app_invite',
      'app_invite_ios',
      'app_invite_android',
    ];

    test('round-trips every wire value', () {
      for (final value in dbValues) {
        expect(NotificationEvent.fromDb(value).toDb(), value);
      }
    });

    test('carries the 17 notification_event values, plus unknown', () {
      // Five from the original schema, `custom_message` from the manual-send
      // migration, the two visitor events from 20260912100100,
      // `announcement` from 20260917100000, the three acknowledgements from
      // 20260920100000, `membership_renewed` from 20261011100000,
      // `pin_reset` from 20261209150000 and the three invites from
      // 20261210050000.
      //
      // The count is not pedantry; it is the only thing that fails when the
      // database grows a value nobody told this app about. (The delivery log
      // used to die on `pin_reset` and `app_invite*` for exactly that reason;
      // `unknown` now keeps it alive, and this test is what says it is time to
      // add the real value.)
      expect(
        NotificationEvent.values.map((e) => e.wire).toList(),
        <String>[...dbValues, 'unknown'],
      );
    });

    test('camelCase names map to their snake_case wire values', () {
      expect(NotificationEvent.renewalReminder.wire, 'renewal_reminder');
      expect(NotificationEvent.visitorFollowUp.wire, 'visitor_follow_up');
      expect(NotificationEvent.pinReset.wire, 'pin_reset');
      expect(NotificationEvent.appInvite.wire, 'app_invite');
      expect(NotificationEvent.appInviteIos.wire, 'app_invite_ios');
      expect(NotificationEvent.appInviteAndroid.wire, 'app_invite_android');
      expect(
        NotificationEvent.fromDb('custom_message'),
        NotificationEvent.customMessage,
      );
    });

    test('a value this build does not know decodes to unknown', () {
      // A delivery log must never die because the server learned a new kind of
      // message. This is the exception to "fail loudly" for this enum only.
      expect(
        NotificationEvent.fromDb('brand_new_event'),
        NotificationEvent.unknown,
      );
    });

    test('unknown is never sent to the server', () {
      expect(() => NotificationEvent.unknown.toDb(), throwsStateError);
    });

    test('selectable is every value but unknown, in declared order', () {
      expect(
        NotificationEvent.selectable,
        NotificationEvent.values
            .where((e) => e != NotificationEvent.unknown)
            .toList(),
      );
      expect(
        NotificationEvent.selectable.map((e) => e.wire).toList(),
        dbValues,
      );
    });
  });

  group('NotificationProviderKind', () {
    // The eight values `notification_provider` carries. `unknown` is this app's
    // own stand-in for a gateway a newer server names.
    const List<String> dbValues = <String>[
      'sparrow_sms',
      'aakash_sms',
      'smspasal_sms',
      'viber_business',
      'resend_email',
      'custom_http',
      'log_only',
      'device_sim',
    ];

    test('round-trips every wire value', () {
      for (final value in dbValues) {
        expect(NotificationProviderKind.fromDb(value).toDb(), value);
      }
    });

    test('carries the 8 notification_provider values, plus unknown', () {
      expect(
        NotificationProviderKind.values.map((e) => e.wire).toList(),
        <String>[...dbValues, 'unknown'],
      );
    });

    test('log_only is carried, because the column can return it', () {
      // It is a development sink and is deliberately absent from the gateway
      // picker -- but a row written with it still has to decode, or the log
      // throws on a message that was sent perfectly well.
      expect(
        NotificationProviderKind.fromDb('log_only'),
        NotificationProviderKind.logOnly,
      );
    });

    test('device_sim is carried: a gym phone sent it, not a gateway', () {
      // 126 rows in production were written with it before this build knew it.
      expect(
        NotificationProviderKind.fromDb('device_sim'),
        NotificationProviderKind.deviceSim,
      );
    });

    test('a gateway this build does not know decodes to unknown', () {
      expect(
        NotificationProviderKind.fromDb('twilio'),
        NotificationProviderKind.unknown,
      );
    });

    test('unknown is never sent to the server', () {
      expect(() => NotificationProviderKind.unknown.toDb(), throwsStateError);
    });
  });

  group('NotificationStatus', () {
    test('round-trips every wire value', () {
      for (final value in [
        'queued',
        'sending',
        'sent',
        'failed',
        'cancelled',
        'skipped',
      ]) {
        expect(NotificationStatus.fromDb(value).toDb(), value);
      }
    });

    test('carries exactly the six values notification_status has', () {
      expect(
        NotificationStatus.values.map((e) => e.wire).toList(),
        ['queued', 'sending', 'sent', 'failed', 'cancelled', 'skipped'],
      );
    });

    test('skipped is its own state, not a spelling of failed', () {
      // The distinction the whole delivery log rests on: a skipped message is
      // one the gym deliberately did not send.
      expect(
        NotificationStatus.fromDb('skipped'),
        isNot(NotificationStatus.failed),
      );
    });

    test('throws UnknownEnumValue on a bogus value', () {
      expect(
        () => NotificationStatus.fromDb('delivered'),
        throwsA(isA<UnknownEnumValue>()),
      );
    });
  });

  group('CardStockStatus', () {
    test('round-trips every wire value', () {
      for (final value in ['free', 'lost', 'retired']) {
        expect(CardStockStatus.fromDb(value).toDb(), value);
      }
    });

    test('throws UnknownEnumValue on a bogus value', () {
      // "assigned" is the trap: it is what the list shows, and it is not a
      // value the column can hold -- see the enum's own comment.
      for (final value in ['assigned', 'bogus']) {
        expect(
          () => CardStockStatus.fromDb(value),
          throwsA(isA<UnknownEnumValue>()),
          reason: value,
        );
      }
    });
  });
}
