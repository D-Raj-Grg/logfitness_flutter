// The jsonb the Phone RPCs return, decoded. Fixtures are the shapes
// `20261206130300_sim_phone_staff_rpcs.sql` builds, key for key, so a rename
// upstream fails here rather than as a blank thread on a phone.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

Map<String, dynamic> _inbound({
  String id = 'in-1',
  String body = 'Is the gym open tomorrow?',
  bool read = false,
  String? keyword,
}) => <String, dynamic>{
  'id': id,
  'dir': 'in',
  'body': body,
  'at': '2026-12-09T06:12:00.123456+00:00',
  'parts': 1,
  'keyword': keyword,
  'read': read,
};

Map<String, dynamic> _outbound({
  String id = 'out-1',
  String status = 'sent',
  String? deliveryStatus,
  String event = 'custom_message',
}) => <String, dynamic>{
  'id': id,
  'dir': 'out',
  'body': 'Yes, 6am to 9pm.',
  'at': '2026-12-09T06:14:00+00:00',
  'sent_at': '2026-12-09T06:14:30+00:00',
  'status': status,
  'delivery_status': deliveryStatus,
  'delivered_at': null,
  'route': 'sim',
  'provider': 'device_sim',
  'event': event,
  'last_error': null,
};

void main() {
  group('PhoneConversation', () {
    test('decodes what phone_conversations builds', () {
      final PhoneConversation row =
          PhoneConversation.fromJson(<String, dynamic>{
            'msisdn': '9812345678',
            'member_id': 'm-1',
            'member_name': 'Anjali Shrestha',
            'visitor_id': null,
            'visitor_name': null,
            'last_at': '2026-12-09T06:14:00+00:00',
            'last_body': 'Yes, 6am to 9pm.',
            'last_dir': 'out',
            'last_status': 'sent',
            'last_delivery': 'delivered',
            'unread': 2,
          });

      expect(row.msisdn, '9812345678');
      expect(row.displayName, 'Anjali Shrestha');
      expect(row.lastDir, PhoneDirection.outbound);
      expect(row.lastDelivery, PhoneDeliveryStatus.delivered);
      expect(row.lastAt, DateTime.utc(2026, 12, 9, 6, 14));
      expect(row.unread, 2);
    });

    test(
      'a number nobody owns has no name, and an inbound last message has no status',
      () {
        final PhoneConversation row =
            PhoneConversation.fromJson(<String, dynamic>{
              'msisdn': 'IDNTCAlert',
              'member_id': null,
              'member_name': null,
              'visitor_id': null,
              'visitor_name': null,
              'last_at': '2026-12-09T06:14:00+00:00',
              'last_body': 'Your pack expires.',
              'last_dir': 'in',
              'last_status': null,
              'last_delivery': null,
              'unread': 0,
            });

        expect(row.displayName, isNull);
        expect(row.lastDir, PhoneDirection.inbound);
        expect(row.lastDelivery, isNull);
      },
    );

    test('a walk-in is named when there is no member', () {
      final PhoneConversation row =
          PhoneConversation.fromJson(<String, dynamic>{
            'msisdn': '9812345678',
            'member_id': null,
            'member_name': null,
            'visitor_id': 'v-1',
            'visitor_name': 'Bikash',
            'last_at': '2026-12-09T06:14:00+00:00',
            'last_body': 'Hi',
            'last_dir': 'in',
            'unread': 1,
          });

      expect(row.displayName, 'Bikash');
    });
  });

  group('PhoneThread', () {
    PhoneThread decode(List<Map<String, dynamic>> messages) =>
        PhoneThread.fromJson(<String, dynamic>{
          'msisdn': '9812345678',
          'member': <String, dynamic>{
            'id': 'm-1',
            'name': 'Anjali Shrestha',
            'code': 'M00094',
          },
          'visitor': null,
          'opted_out': true,
          'messages': messages,
        });

    test('tells the two message shapes apart by dir', () {
      final PhoneThread thread = decode(<Map<String, dynamic>>[
        _inbound(),
        _outbound(),
      ]);

      expect(thread.messages[0], isA<PhoneInboundMessage>());
      expect(thread.messages[1], isA<PhoneOutboundMessage>());
      expect(thread.member?.code, 'M00094');
      expect(thread.optedOut, isTrue);
      expect(thread.displayName, 'Anjali Shrestha');
    });

    test('an outbound message carries its status, route and reason', () {
      final PhoneOutboundMessage sent =
          decode(<Map<String, dynamic>>[
                _outbound(deliveryStatus: 'delivered'),
              ]).messages.single
              as PhoneOutboundMessage;

      expect(sent.status, NotificationStatus.sent);
      expect(sent.deliveryStatus, PhoneDeliveryStatus.delivered);
      expect(sent.route, 'sim');
      expect(sent.event, NotificationEvent.customMessage);
      expect(sent.sentAt, DateTime.utc(2026, 12, 9, 6, 14, 30));
    });

    test('a reason a newer server knows reads as Other, not as a failure', () {
      final PhoneOutboundMessage sent =
          decode(<Map<String, dynamic>>[
                _outbound(event: 'a_new_reminder'),
              ]).messages.single
              as PhoneOutboundMessage;

      expect(sent.event, NotificationEvent.unknown);
    });

    test('a delivery report this build does not know reads as no report', () {
      final PhoneOutboundMessage sent =
          decode(<Map<String, dynamic>>[
                _outbound(deliveryStatus: 'expired'),
              ]).messages.single
              as PhoneOutboundMessage;

      expect(sent.deliveryStatus, isNull);
    });

    test('an inbound STOP is a keyword the thread can annotate', () {
      final PhoneInboundMessage stop =
          decode(<Map<String, dynamic>>[
                _inbound(keyword: 'stop'),
              ]).messages.single
              as PhoneInboundMessage;

      expect(stop.keyword, PhoneKeyword.stop);
      expect(stop.read, isFalse);
    });

    test(
      'counts what opening the thread would clear, and what is still moving',
      () {
        final PhoneThread thread = decode(<Map<String, dynamic>>[
          _inbound(id: 'in-1'),
          _inbound(id: 'in-2', read: true),
          _outbound(id: 'out-1', status: 'queued'),
          _outbound(id: 'out-2', status: 'sending'),
          _outbound(id: 'out-3', deliveryStatus: 'pending'),
          _outbound(id: 'out-4', deliveryStatus: 'delivered'),
          _outbound(id: 'out-5', status: 'failed'),
        ]);

        expect(thread.unreadCount, 1);
        expect(thread.waitingCount, 3);
      },
    );

    test('an empty thread is a thread, not an error', () {
      final PhoneThread thread = decode(<Map<String, dynamic>>[]);

      expect(thread.messages, isEmpty);
      expect(thread.unreadCount, 0);
      expect(thread.waitingCount, 0);
    });
  });

  group('PhoneUnreadCounts', () {
    test('reads sms and calls, and adds them for the badge', () {
      final PhoneUnreadCounts counts = PhoneUnreadCounts.fromJson(
        <String, dynamic>{'sms': 3, 'calls': 2},
      );

      expect(counts.sms, 3);
      expect(counts.calls, 2);
      expect(counts.total, 5);
    });

    test('a missing or null count is zero, as the console reads it', () {
      expect(PhoneUnreadCounts.fromJson(null), PhoneUnreadCounts.none);
      expect(
        PhoneUnreadCounts.fromJson(<String, dynamic>{'sms': null}),
        PhoneUnreadCounts.none,
      );
      expect(PhoneUnreadCounts.fromJson(<String, dynamic>{}).total, 0);
    });
  });

  group('PhoneSendResult', () {
    test('keeps the number the database normalised', () {
      final PhoneSendResult result = PhoneSendResult.fromJson(<String, dynamic>{
        'id': 'n-1',
        'status': 'queued',
        'to': '9812345678',
      });

      expect(result.to, '9812345678');
      expect(result.status, 'queued');
    });
  });

  group('SimCall', () {
    Map<String, dynamic> row({String? seenAt, String? endedAt}) =>
        <String, dynamic>{
          'id': 'c-1',
          'org_id': 'org-1',
          'device_id': 'd-1',
          'from_msisdn': '9812345678',
          'member_id': 'm-1',
          'visitor_id': null,
          'started_at': '2026-12-09T06:00:00+00:00',
          'ended_at': endedAt,
          'rings': 4,
          'forward_to': null,
          'seen_at': seenAt,
          'seen_by': null,
          'created_at': '2026-12-09T06:00:05+00:00',
        };

    test('decodes a row, ignoring the columns the screen cannot use', () {
      final SimCall call = SimCall.fromJson(row());

      expect(call.fromMsisdn, '9812345678');
      expect(call.rings, 4);
      expect(call.seenAt, isNull);
      expect(call.displayName, isNull);
    });

    test('a hidden number has no from', () {
      final Map<String, dynamic> hidden = row()..['from_msisdn'] = null;

      expect(SimCall.fromJson(hidden).fromMsisdn, isNull);
    });

    test('the looked-up name is not part of the row', () {
      final SimCall named = SimCall.fromJson(
        row(),
      ).copyWith(memberName: 'Anjali Shrestha');

      expect(named.displayName, 'Anjali Shrestha');
    });
  });

  group('SimCallPage', () {
    test('has more until the pages loaded cover the whole log', () {
      const SimCallPage page = SimCallPage(
        rows: <SimCall>[],
        total: 120,
        page: 2,
        pageSize: 50,
      );

      expect(page.hasMore, isTrue);
      expect(
        const SimCallPage(
          rows: <SimCall>[],
          total: 100,
          page: 2,
          pageSize: 50,
        ).hasMore,
        isFalse,
      );
    });
  });

  group('SmsOptOut', () {
    test('distinguishes a number that texted STOP from one added by hand', () {
      final SmsOptOut stop = SmsOptOut.fromJson(<String, dynamic>{
        'org_id': 'org-1',
        'msisdn': '9812345678',
        'source': 'sms_stop',
        'created_at': '2026-12-01T05:00:00+00:00',
      });
      final SmsOptOut staff = SmsOptOut.fromJson(<String, dynamic>{
        'msisdn': '9812345679',
        'source': 'staff',
        'created_at': '2026-12-01T05:00:00+00:00',
      });

      expect(stop.textedStop, isTrue);
      expect(staff.textedStop, isFalse);
    });
  });

  group('phoneConversationsParams', () {
    test(
      'sends the limit and no search when there is nothing to search for',
      () {
        expect(phoneConversationsParams(limit: 50), <String, dynamic>{
          'p_limit': 50,
        });
        expect(
          phoneConversationsParams(search: '   ', limit: 50),
          <String, dynamic>{'p_limit': 50},
        );
      },
    );

    test('trims a search', () {
      expect(
        phoneConversationsParams(search: ' Anjali ', limit: 50),
        <String, dynamic>{'p_search': 'Anjali', 'p_limit': 50},
      );
    });
  });
}
