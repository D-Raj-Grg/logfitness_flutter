// The Phone screen's read and write controllers, against a fake repository.
//
// The two behaviours the brief names are here: a thread marks itself read when
// it is opened, and a send is judged with the console's sentences before any
// round trip. The rest is what keeps a poll from hurting: a refresh never
// blanks a list, and a failed one hands its failure back.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every `overrides`
// list below stays an untyped literal.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/phone/phone_actions_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_inbox_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_thread_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'phone_fakes.dart';

ProviderContainer _container(
  FakePhoneRepository repository, {
  Set<StaffCapability> capabilities = const <StaffCapability>{
    StaffCapability.usePhone,
  },
}) {
  final ProviderContainer container = ProviderContainer(
    // Riverpod 3 retries a failed provider ten times, showing it as loading in
    // between; a test of the failure wants the failure.
    retry: (int count, Object error) => null,
    overrides: [
      phoneRepositoryProvider.overrideWithValue(repository),
      staffCapabilitiesProvider.overrideWithValue(capabilities),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Lets fire-and-forget work the controllers start (marking read, refreshing
/// the list) run to completion.
Future<void> _settle() async {
  for (int i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('PhoneConversations', () {
    test('loads the list, and a search re-queries it', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        conversations: <PhoneConversation>[
          conversation('9812345678', memberName: 'Anjali Shrestha'),
          conversation('9800000001', visitorName: 'Bikash'),
        ],
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneConversationsProvider, (_, _) {});

      expect(
        (await container.read(phoneConversationsProvider.future)).length,
        2,
      );

      container.read(phoneSearchProvider.notifier).set('  anjali ');
      final List<PhoneConversation> found = await container.read(
        phoneConversationsProvider.future,
      );

      expect(found.map((PhoneConversation c) => c.msisdn), <String>[
        '9812345678',
      ]);
      expect(repository.log, contains('phoneConversations(anjali)'));
    });

    test('a refresh swaps the rows in without going back to loading', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        conversations: <PhoneConversation>[conversation('9812345678')],
      );
      final ProviderContainer container = _container(repository);
      final List<AsyncValue<List<PhoneConversation>>> seen =
          <AsyncValue<List<PhoneConversation>>>[];
      container.listen(
        phoneConversationsProvider,
        (_, AsyncValue<List<PhoneConversation>> next) => seen.add(next),
      );
      await container.read(phoneConversationsProvider.future);
      seen.clear();

      repository.conversations = <PhoneConversation>[
        conversation('9812345678'),
        conversation('9800000001', unread: 1),
      ];
      final AppFailure? failure = await container
          .read(phoneConversationsProvider.notifier)
          .refresh();

      expect(failure, isNull);
      expect(container.read(phoneConversationsProvider).value!.length, 2);
      // The point of not invalidating: a 45 s poll must not flash a spinner.
      expect(
        seen.any((AsyncValue<List<PhoneConversation>> v) => v.isLoading),
        isFalse,
      );
    });

    test('a failed refresh keeps the list and returns the failure', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        conversations: <PhoneConversation>[conversation('9812345678')],
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneConversationsProvider, (_, _) {});
      await container.read(phoneConversationsProvider.future);

      repository.failNext['phoneConversations'] = const AppFailure(
        FailureKind.refused,
        'Only the owner or a manager can use the phone',
      );
      final AppFailure? failure = await container
          .read(phoneConversationsProvider.notifier)
          .refresh();

      expect(failure, isNotNull);
      expect(failure!.isRefusal, isTrue);
      expect(failure.message, 'Only the owner or a manager can use the phone');
      expect(container.read(phoneConversationsProvider).value!.length, 1);
    });

    test('a list that never loaded becomes the error, not a blank', () async {
      final FakePhoneRepository repository = FakePhoneRepository();
      repository.failNext['phoneConversations'] = const AppFailure(
        FailureKind.offline,
        'No connection',
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneConversationsProvider, (_, _) {});

      await expectLater(
        container.read(phoneConversationsProvider.future),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  group('PhoneThreadController', () {
    test(
      'marks the thread read when it is opened, and says so locally',
      () async {
        final FakePhoneRepository repository = FakePhoneRepository(
          threads: <String, PhoneThread>{
            '9812345678': thread('9812345678', <PhoneMessage>[
              inbound('in-1'),
              inbound('in-2', body: 'Hello?'),
              outbound('out-1'),
            ], memberName: 'Anjali Shrestha'),
          },
        );
        final ProviderContainer container = _container(repository);
        container.listen(
          phoneThreadControllerProvider('9812345678'),
          (_, _) {},
        );

        final PhoneThread opened = await container.read(
          phoneThreadControllerProvider('9812345678').future,
        );
        expect(opened.unreadCount, 2);
        await _settle();

        expect(repository.count('phoneMarkRead'), 1);
        expect(repository.log, contains('phoneMarkRead(9812345678)'));
        // What is on screen drops its unread count without another read.
        expect(
          container
              .read(phoneThreadControllerProvider('9812345678'))
              .value!
              .unreadCount,
          0,
        );
        expect(repository.count('phoneThread'), 1);
      },
    );

    test('a thread with nothing unread is not marked', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        threads: <String, PhoneThread>{
          '9812345678': thread('9812345678', <PhoneMessage>[
            inbound('in-1', read: true),
            outbound('out-1'),
          ]),
        },
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneThreadControllerProvider('9812345678'), (_, _) {});

      await container.read(phoneThreadControllerProvider('9812345678').future);
      await _settle();

      expect(repository.count('phoneMarkRead'), 0);
    });

    test('moves the badge and the list once it is marked', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        conversations: <PhoneConversation>[
          conversation('9812345678', unread: 1),
        ],
        counts: const PhoneUnreadCounts(sms: 1, calls: 0),
        threads: <String, PhoneThread>{
          '9812345678': thread('9812345678', <PhoneMessage>[inbound('in-1')]),
        },
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneConversationsProvider, (_, _) {});
      container.listen(phoneUnreadProvider, (_, _) {});
      await container.read(phoneConversationsProvider.future);
      await container.read(phoneUnreadProvider.future);
      expect(repository.count('phoneUnreadCounts'), 1);
      expect(repository.count('phoneConversations'), 1);

      container.listen(phoneThreadControllerProvider('9812345678'), (_, _) {});
      await container.read(phoneThreadControllerProvider('9812345678').future);
      await _settle();

      // The sidebar badge is re-read, and so is the dot in the list.
      expect(repository.count('phoneUnreadCounts'), 2);
      expect(repository.count('phoneConversations'), 2);
    });

    test(
      'an SMS that arrives while the thread is open is marked on the next read',
      () async {
        final FakePhoneRepository repository = FakePhoneRepository(
          threads: <String, PhoneThread>{
            '9812345678': thread('9812345678', <PhoneMessage>[
              inbound('in-1', read: true),
            ]),
          },
        );
        final ProviderContainer container = _container(repository);
        container.listen(
          phoneThreadControllerProvider('9812345678'),
          (_, _) {},
        );
        await container.read(
          phoneThreadControllerProvider('9812345678').future,
        );
        await _settle();
        expect(repository.count('phoneMarkRead'), 0);

        repository.threads['9812345678'] = thread('9812345678', <PhoneMessage>[
          inbound('in-1', read: true),
          inbound('in-2', body: 'Still there?'),
        ]);
        await container
            .read(phoneThreadControllerProvider('9812345678').notifier)
            .refresh();
        await _settle();

        expect(repository.count('phoneMarkRead'), 1);
        expect(
          container
              .read(phoneThreadControllerProvider('9812345678'))
              .value!
              .unreadCount,
          0,
        );
      },
    );

    test('a failed mark leaves the thread on screen and unread', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        threads: <String, PhoneThread>{
          '9812345678': thread('9812345678', <PhoneMessage>[inbound('in-1')]),
        },
      );
      repository.failNext['phoneMarkRead'] = const AppFailure(
        FailureKind.offline,
        'No connection',
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneThreadControllerProvider('9812345678'), (_, _) {});

      await container.read(phoneThreadControllerProvider('9812345678').future);
      await _settle();

      final AsyncValue<PhoneThread> now = container.read(
        phoneThreadControllerProvider('9812345678'),
      );
      expect(now.hasError, isFalse);
      expect(now.value!.unreadCount, 1);
    });

    test('a failed refresh keeps the thread and returns the failure', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        threads: <String, PhoneThread>{
          '9812345678': thread('9812345678', <PhoneMessage>[outbound('out-1')]),
        },
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneThreadControllerProvider('9812345678'), (_, _) {});
      await container.read(phoneThreadControllerProvider('9812345678').future);

      repository.failNext['phoneThread'] = const AppFailure(
        FailureKind.offline,
        'No connection',
      );
      final AppFailure? failure = await container
          .read(phoneThreadControllerProvider('9812345678').notifier)
          .refresh();

      expect(failure?.kind, FailureKind.offline);
      expect(
        container
            .read(phoneThreadControllerProvider('9812345678'))
            .value!
            .messages
            .length,
        1,
      );
    });
  });

  group('PhoneCalls', () {
    test(
      'marks every call seen when the tab opens, and remembers which were new',
      () async {
        final FakePhoneRepository repository = FakePhoneRepository(
          calls: <SimCall>[
            call('c-1'),
            call('c-2', seenAt: DateTime.utc(2026, 12, 9)),
          ],
          counts: const PhoneUnreadCounts(sms: 0, calls: 1),
        );
        final ProviderContainer container = _container(repository);
        container.listen(phoneCallsProvider, (_, _) {});
        container.listen(phoneUnreadProvider, (_, _) {});
        await container.read(phoneUnreadProvider.future);

        final PhoneCallsState opened = await container.read(
          phoneCallsProvider.future,
        );
        await _settle();

        expect(opened.freshIds, <String>{'c-1'});
        expect(repository.count('phoneMarkCallsSeen'), 1);
        // The badge is re-read.
        expect(repository.count('phoneUnreadCounts'), 2);
        final PhoneCallsState now = container.read(phoneCallsProvider).value!;
        // Seen on the server, but still highlighted until the reader leaves.
        expect(now.rows.every((SimCall c) => c.seenAt != null), isTrue);
        expect(now.isNew(now.rows.first), isTrue);
        expect(now.isNew(now.rows.last), isFalse);
      },
    );

    test('nothing unseen means nothing to mark', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        calls: <SimCall>[call('c-1', seenAt: DateTime.utc(2026, 12, 9))],
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneCallsProvider, (_, _) {});

      await container.read(phoneCallsProvider.future);
      await _settle();

      expect(repository.count('phoneMarkCallsSeen'), 0);
    });

    test('loads the next page, and keeps the rows when it cannot', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        calls: <SimCall>[
          for (int i = 0; i < 60; i++)
            call('c-$i', seenAt: DateTime.utc(2026, 12, 9)),
        ],
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneCallsProvider, (_, _) {});
      final PhoneCallsState first = await container.read(
        phoneCallsProvider.future,
      );
      expect(first.rows.length, 50);
      expect(first.hasMore, isTrue);

      repository.failNext['listSimCalls'] = const AppFailure(
        FailureKind.offline,
        'No connection',
      );
      await container.read(phoneCallsProvider.notifier).loadMore();
      PhoneCallsState now = container.read(phoneCallsProvider).value!;
      expect(now.rows.length, 50);
      expect(now.appendFailure?.kind, FailureKind.offline);
      expect(now.loadingMore, isFalse);

      await container.read(phoneCallsProvider.notifier).loadMore();
      now = container.read(phoneCallsProvider).value!;
      expect(now.rows.length, 60);
      expect(now.hasMore, isFalse);
      expect(now.appendFailure, isNull);
    });

    test('a refresh keeps as many pages as the reader has loaded', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        calls: <SimCall>[
          for (int i = 0; i < 60; i++)
            call('c-$i', seenAt: DateTime.utc(2026, 12, 9)),
        ],
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneCallsProvider, (_, _) {});
      await container.read(phoneCallsProvider.future);
      await container.read(phoneCallsProvider.notifier).loadMore();

      final AppFailure? failure = await container
          .read(phoneCallsProvider.notifier)
          .refresh();

      expect(failure, isNull);
      expect(container.read(phoneCallsProvider).value!.rows.length, 60);
      expect(repository.log.last, 'listSimCalls(1,100)');
    });
  });

  group('PhoneActions', () {
    test(
      'an invalid number is refused with the console sentence and no round trip',
      () async {
        final FakePhoneRepository repository = FakePhoneRepository();
        final ProviderContainer container = _container(repository);

        final PhoneActionResult result = await container
            .read(phoneActionsProvider.notifier)
            .sendNew(to: '014412345', body: 'Hello');

        expect(result, isA<PhoneActionInvalid>());
        expect(
          (result as PhoneActionInvalid).toError,
          'Enter a Nepali mobile number (98XXXXXXXX)',
        );
        expect(repository.sent, isEmpty);
      },
    );

    test('an empty message says to write one first', () async {
      final FakePhoneRepository repository = FakePhoneRepository();
      final ProviderContainer container = _container(repository);

      final PhoneActionResult result = await container
          .read(phoneActionsProvider.notifier)
          .sendNew(to: '9812345678', body: '   ');

      expect((result as PhoneActionInvalid).bodyError, 'Write a message first');
      expect(repository.sent, isEmpty);
    });

    test('a message past 1000 characters is refused', () async {
      final FakePhoneRepository repository = FakePhoneRepository();
      final ProviderContainer container = _container(repository);

      final PhoneActionResult result = await container
          .read(phoneActionsProvider.notifier)
          .reply(msisdn: '9812345678', body: 'a' * 1001);

      expect(
        (result as PhoneActionInvalid).bodyError,
        'A message is at most 1000 characters',
      );
      expect(repository.sent, isEmpty);
    });

    test('a new message goes out cleaned, and says it is queued', () async {
      final FakePhoneRepository repository = FakePhoneRepository();
      final ProviderContainer container = _container(repository);

      final PhoneActionResult result = await container
          .read(phoneActionsProvider.notifier)
          .sendNew(to: '98123 45678', body: '  See you at 6.  ');

      expect(result, isA<PhoneActionSucceeded>());
      final PhoneActionSucceeded sent = result as PhoneActionSucceeded;
      expect(sent.message, 'Queued. It goes out within a minute.');
      expect(sent.to, '9812345678');
      expect(repository.sent, <String>['9812345678|See you at 6.']);
    });

    test('a reply says Queued. and refreshes what is open', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        conversations: <PhoneConversation>[conversation('9812345678')],
        threads: <String, PhoneThread>{
          '9812345678': thread('9812345678', <PhoneMessage>[
            inbound('in-1', read: true),
          ]),
        },
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneConversationsProvider, (_, _) {});
      container.listen(phoneThreadControllerProvider('9812345678'), (_, _) {});
      container.listen(phoneUnreadProvider, (_, _) {});
      await container.read(phoneConversationsProvider.future);
      await container.read(phoneThreadControllerProvider('9812345678').future);
      await container.read(phoneUnreadProvider.future);

      final PhoneActionResult result = await container
          .read(phoneActionsProvider.notifier)
          .reply(msisdn: '9812345678', body: 'Yes, 6am to 9pm.');
      await _settle();

      expect((result as PhoneActionSucceeded).message, 'Queued.');
      expect(repository.count('phoneConversations'), 2);
      expect(repository.count('phoneThread'), 2);
      expect(repository.count('phoneUnreadCounts'), 2);
    });

    test(
      "a 42501 from phone_send keeps the database's sentence, as a refusal",
      () async {
        final FakePhoneRepository repository = FakePhoneRepository();
        // What the server raises; the fake maps it as the repository does.
        repository.failNext['phoneSend'] = const PostgrestException(
          message: 'Only the owner or a manager can use the phone',
          code: '42501',
        );
        final ProviderContainer container = _container(repository);

        final PhoneActionResult result = await container
            .read(phoneActionsProvider.notifier)
            .sendNew(to: '9812345678', body: 'Hi');

        expect(result, isA<PhoneActionFailed>());
        final AppFailure failure = (result as PhoneActionFailed).failure;
        expect(failure.isRefusal, isTrue);
        expect(failure.code, '42501');
        expect(
          failure.message,
          'Only the owner or a manager can use the phone',
        );
        expect(failure.cause, isA<PostgrestException>());
        expect(container.read(phoneActionsProvider), isFalse);
      },
    );

    test('a lost reply says it may have been sent and re-reads', () async {
      for (final Object lost in <Object>[
        TimeoutException('lost'),
        const PostgrestException(message: 'Gateway Timeout', code: '504'),
      ]) {
        final FakePhoneRepository repository = FakePhoneRepository()
          ..failNext['phoneSend'] = lost;
        final ProviderContainer container = _container(repository);
        container.listen(phoneConversationsProvider, (_, _) {});
        container.listen(
          phoneThreadControllerProvider('9812345678'),
          (_, _) {},
        );
        await container.read(phoneConversationsProvider.future);
        await container.read(
          phoneThreadControllerProvider('9812345678').future,
        );

        final PhoneActionResult result = await container
            .read(phoneActionsProvider.notifier)
            .reply(msisdn: '9812345678', body: 'Hi');
        await Future<void>.delayed(Duration.zero);

        expect((result as PhoneActionFailed).failure.message, kPhoneMaybeSent);
        expect(repository.count('phoneConversations'), 2);
        expect(repository.count('phoneThread'), 2);
      }
    });

    test(
      'a raw exception thrown inside an action is mapped the same way',
      () async {
        // Not every throw goes through the repository (a controller step may
        // throw on its own), so `_run` maps too, with the same function.
        final ProviderContainer container = ProviderContainer(
          retry: (int count, Object error) => null,
          overrides: [phoneRepositoryProvider.overrideWithValue(_ThrowsRaw())],
        );
        addTearDown(container.dispose);

        final PhoneActionResult result = await container
            .read(phoneActionsProvider.notifier)
            .sendNew(to: '9812345678', body: 'Hi');

        expect(
          (result as PhoneActionFailed).failure.message,
          'Only the owner or a manager can use the phone',
        );
      },
    );

    test(
      'adding an opt-out validates the number, then writes and re-reads the list',
      () async {
        final FakePhoneRepository repository = FakePhoneRepository(
          optOuts: <SmsOptOut>[optOut('9800000001')],
        );
        final ProviderContainer container = _container(repository);
        container.listen(phoneOptOutsProvider, (_, _) {});
        await container.read(phoneOptOutsProvider.future);

        final PhoneActionResult bad = await container
            .read(phoneActionsProvider.notifier)
            .addOptOut('12');
        expect((bad as PhoneActionInvalid).toError, 'Enter a mobile number');
        expect(repository.count('phoneSetOptOut'), 0);

        final PhoneActionResult good = await container
            .read(phoneActionsProvider.notifier)
            .addOptOut('98123-45678');

        expect(
          (good as PhoneActionSucceeded).message,
          'Added. That number gets no more offers.',
        );
        expect(repository.log, contains('phoneSetOptOut(9812345678,true)'));
        expect(
          container
              .read(phoneOptOutsProvider)
              .value!
              .map((SmsOptOut o) => o.msisdn),
          contains('9812345678'),
        );
      },
    );

    test('removing an opt-out brings the number back in', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        optOuts: <SmsOptOut>[optOut('9800000001')],
      );
      final ProviderContainer container = _container(repository);
      container.listen(phoneOptOutsProvider, (_, _) {});
      await container.read(phoneOptOutsProvider.future);

      final PhoneActionResult result = await container
          .read(phoneActionsProvider.notifier)
          .removeOptOut('9800000001');

      expect(
        (result as PhoneActionSucceeded).message,
        'Removed. Offers go to that number again.',
      );
      expect(repository.log, contains('phoneSetOptOut(9800000001,false)'));
      expect(container.read(phoneOptOutsProvider).value, isEmpty);
    });

    test('a manager refused the opt-out sees the database sentence', () async {
      final FakePhoneRepository repository = FakePhoneRepository(
        optOuts: <SmsOptOut>[optOut('9800000001')],
      );
      repository.failNext['phoneSetOptOut'] = const PostgrestException(
        message: 'Only the owner can change who gets offers',
        code: '42501',
      );
      final ProviderContainer container = _container(repository);

      final PhoneActionResult result = await container
          .read(phoneActionsProvider.notifier)
          .removeOptOut('9800000001');

      final AppFailure failure = (result as PhoneActionFailed).failure;
      expect(failure.message, 'Only the owner can change who gets offers');
      expect(failure.isRefusal, isTrue);
    });
  });
}

/// A repository whose `phoneSend` throws the raw exception the server sent,
/// with no repository guard in between.
class _ThrowsRaw extends FakePhoneRepository {
  @override
  Future<PhoneSendResult> phoneSend(String to, String body) =>
      throw const PostgrestException(
        message: 'Only the owner or a manager can use the phone',
        code: '42501',
      );
}
