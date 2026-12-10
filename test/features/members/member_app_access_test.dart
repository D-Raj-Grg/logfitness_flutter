// A member's "Mobile app" row and "App activity": where they stand with the
// app, and what became of each invite.
//
// The activity cannot just list messages. A queued invite carries the PIN and is
// hidden from staff until it has gone, so an `app_invited_at` newer than every
// visible invite is the invite still going out. Without it an invite pressed ten
// seconds ago is missing from the log and gets pressed again -- and every press
// makes a new PIN.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides list
// stays an untyped literal (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/app_invite_repository.dart';
import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/data/notifications/notification_message.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/members/member_app_access.dart';

import 'app_invite_fakes.dart';

Member _member({
  DateTime? invitedAt,
  String? invitedVia,
  DateTime? firstLogin,
  DateTime? lastLogin,
  String? authUserId,
  DateTime? acceptedAt,
}) => Member(
  id: 'm-1',
  orgId: 'org-1',
  homeBranchId: 'branch-1',
  authUserId: authUserId,
  memberCode: 'M-0001',
  fullName: 'Anjali Shrestha',
  phone: '9800000000',
  status: MemberStatus.active,
  joinedOn: DateTime.utc(2026, 1, 4),
  acceptedAt: acceptedAt,
  appInvitedAt: invitedAt,
  appInvitedVia: invitedVia,
  appFirstLoginAt: firstLogin,
  appLastLoginAt: lastLogin,
  createdAt: DateTime.utc(2026, 1, 4),
  updatedAt: DateTime.utc(2026, 1, 4),
);

NotificationMessage _invite({
  required DateTime at,
  NotificationStatus status = NotificationStatus.sent,
  NotificationEvent event = NotificationEvent.appInvite,
  NotificationChannel channel = NotificationChannel.sms,
  String? deliveryStatus,
  DateTime? deliveredAt,
  String? lastError,
  DateTime? sentAt,
}) => NotificationMessage(
  id: 'n-${at.millisecondsSinceEpoch}',
  orgId: 'org-1',
  memberId: 'm-1',
  channel: channel,
  event: event,
  toAddress: '9800000000',
  body: 'Hi',
  status: status,
  attempts: 1,
  scheduledFor: at,
  nextAttemptAt: at,
  lastError: lastError,
  sentAt: sentAt ?? at,
  deliveryStatus: deliveryStatus,
  deliveredAt: deliveredAt,
  dedupeKey: 'k-${at.millisecondsSinceEpoch}',
  createdAt: at,
  updatedAt: at,
);

class _FakeNotificationsRepository implements NotificationsRepository {
  _FakeNotificationsRepository(this.rows);

  final List<NotificationMessage> rows;

  @override
  Future<List<NotificationMessage>> listNotificationsForMember(
    String memberId, {
    int limit = 25,
  }) async => rows;

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

void main() {
  group('memberAppAccessStatus', () {
    test('never invited', () {
      final MemberAppAccessStatus status = memberAppAccessStatus(_member());
      expect(status.text, 'Not invited yet');
      expect(status.tone, AppAccessTone.idle);
      expect(status.buttonLabel, 'Invite to the app');
      expect(status.active, isFalse);
    });

    test('invited by SMS is a warning with the date and the channel', () {
      final MemberAppAccessStatus status = memberAppAccessStatus(
        _member(invitedAt: DateTime.utc(2026, 12, 1, 5), invitedVia: 'sms'),
      );
      expect(status.text, 'Invited 01 Dec 2026 by SMS');
      expect(status.tone, AppAccessTone.warn);
      expect(status.buttonLabel, 'Send new invite');
    });

    test('invited by email says so', () {
      expect(
        memberAppAccessStatus(
          _member(invitedAt: DateTime.utc(2026, 12, 1, 5), invitedVia: 'email'),
        ).text,
        'Invited 01 Dec 2026 by email',
      );
    });

    test('an invite with no recorded channel just has the date', () {
      expect(
        memberAppAccessStatus(
          _member(invitedAt: DateTime.utc(2026, 12, 1, 5)),
        ).text,
        'Invited 01 Dec 2026',
      );
    });

    test('signed in beats invited', () {
      final MemberAppAccessStatus status = memberAppAccessStatus(
        _member(
          invitedAt: DateTime.utc(2026, 12, 1, 5),
          invitedVia: 'sms',
          firstLogin: DateTime.utc(2026, 12, 2, 5),
        ),
      );
      expect(status.text, 'Signed in to the app 02 Dec 2026');
      expect(status.tone, AppAccessTone.ok);
      expect(status.active, isTrue);
      expect(status.buttonLabel, 'Send new invite');
    });

    test('the old email sign-up still counts as active', () {
      final MemberAppAccessStatus status = memberAppAccessStatus(
        _member(authUserId: 'u-1', acceptedAt: DateTime.utc(2026, 3, 1, 5)),
      );
      expect(status.text, 'Active since 01 Mar 2026');
      expect(status.active, isTrue);
    });

    test('an accepted_at with no linked account is not active', () {
      expect(
        memberAppAccessStatus(
          _member(acceptedAt: DateTime.utc(2026, 3, 1, 5)),
        ).active,
        isFalse,
      );
    });
  });

  group('appActivityEntries', () {
    final DateTime invited = DateTime.utc(2026, 12, 9, 5);

    test('an invite the log has not got yet reads as sending', () {
      final List<AppActivityEntry> entries = appActivityEntries(
        member: _member(invitedAt: invited, invitedVia: 'sms'),
        messages: const <NotificationMessage>[],
      );

      expect(entries, hasLength(1));
      expect(entries.single.title, 'Invite by SMS');
      expect(entries.single.detail, 'Sending...');
      expect(entries.single.tone, AppActivityTone.idle);
    });

    test('an email invite that is still going says by email', () {
      expect(
        appActivityEntries(
          member: _member(invitedAt: invited, invitedVia: 'email'),
          messages: const <NotificationMessage>[],
        ).single.title,
        'Invite by email',
      );
    });

    test('the same invite, once the log shows it, is not listed twice', () {
      final List<AppActivityEntry> entries = appActivityEntries(
        member: _member(invitedAt: invited, invitedVia: 'sms'),
        messages: <NotificationMessage>[
          // Stamped within the same transaction, a moment apart.
          _invite(at: invited.add(const Duration(seconds: 2))),
        ],
      );

      expect(entries, hasLength(1));
      expect(entries.single.title, 'Invite by SMS (download page)');
    });

    test('a newer invite than the newest visible one is still sending', () {
      final List<AppActivityEntry> entries = appActivityEntries(
        member: _member(invitedAt: invited, invitedVia: 'sms'),
        messages: <NotificationMessage>[
          _invite(at: invited.subtract(const Duration(days: 3))),
        ],
      );

      expect(entries.first.detail, 'Sending...');
      expect(entries.last.detail, startsWith('Sent '));
    });

    test('without the log there is no sending guess, only sign-ins', () {
      // Nothing to compare against, so every invite would look unsent.
      final List<AppActivityEntry> entries = appActivityEntries(
        member: _member(
          invitedAt: invited,
          invitedVia: 'sms',
          firstLogin: DateTime.utc(2026, 12, 10, 5),
        ),
        messages: null,
      );

      expect(entries.single.title, 'First signed in to the app');
    });

    test('each invite names its link', () {
      final List<AppActivityEntry> entries = appActivityEntries(
        member: _member(),
        messages: <NotificationMessage>[
          _invite(
            at: DateTime.utc(2026, 12, 3),
            event: NotificationEvent.appInviteAndroid,
            channel: NotificationChannel.email,
          ),
          _invite(
            at: DateTime.utc(2026, 12, 2),
            event: NotificationEvent.appInviteIos,
          ),
          _invite(at: DateTime.utc(2026, 12, 1)),
        ],
      );

      expect(entries.map((AppActivityEntry e) => e.title), <String>[
        'Invite by email (Android link)',
        'Invite by SMS (iPhone link)',
        'Invite by SMS (download page)',
      ]);
    });

    test('other messages are not app activity', () {
      expect(
        appActivityEntries(
          member: _member(),
          messages: <NotificationMessage>[
            _invite(
              at: DateTime.utc(2026, 12, 3),
              event: NotificationEvent.duesReminder,
            ),
            _invite(
              at: DateTime.utc(2026, 12, 2),
              event: NotificationEvent.pinReset,
            ),
          ],
        ),
        isEmpty,
      );
    });

    test('first and last sign-in, newest first, and no repeat when equal', () {
      final DateTime first = DateTime.utc(2026, 12, 2, 5);
      final List<AppActivityEntry> both = appActivityEntries(
        member: _member(
          firstLogin: first,
          lastLogin: DateTime.utc(2026, 12, 9, 5),
        ),
        messages: const <NotificationMessage>[],
      );
      expect(both.map((AppActivityEntry e) => e.title), <String>[
        'Last signed in to the app',
        'First signed in to the app',
      ]);

      final List<AppActivityEntry> once = appActivityEntries(
        member: _member(firstLogin: first, lastLogin: first),
        messages: const <NotificationMessage>[],
      );
      expect(once.single.title, 'First signed in to the app');
    });

    test('only the ten newest are shown', () {
      final List<NotificationMessage> many = <NotificationMessage>[
        for (int i = 0; i < 14; i++)
          _invite(at: DateTime.utc(2026, 12, 14 - i)),
      ];
      expect(
        appActivityEntries(member: _member(), messages: many),
        hasLength(10),
      );
    });

    test('nothing to say is an empty list', () {
      expect(
        appActivityEntries(
          member: _member(),
          messages: const <NotificationMessage>[],
        ),
        isEmpty,
      );
    });
  });

  group('appInviteOutcome', () {
    final DateTime at = DateTime.utc(2026, 12, 9, 5);

    test('failed carries the gateway\'s reason', () {
      final outcome = appInviteOutcome(
        _invite(
          at: at,
          status: NotificationStatus.failed,
          lastError: 'No credit left',
        ),
      );
      expect(outcome.text, 'Failed: No credit left');
      expect(outcome.tone, AppActivityTone.bad);
    });

    test('failed with no reason is just failed', () {
      expect(
        appInviteOutcome(
          _invite(at: at, status: NotificationStatus.failed),
        ).text,
        'Failed',
      );
    });

    test('skipped and cancelled read as not sent', () {
      for (final NotificationStatus status in <NotificationStatus>[
        NotificationStatus.skipped,
        NotificationStatus.cancelled,
      ]) {
        final outcome = appInviteOutcome(_invite(at: at, status: status));
        expect(outcome.text, 'Not sent');
        expect(outcome.tone, AppActivityTone.bad);
      }
    });

    test('sent and delivered says when', () {
      final outcome = appInviteOutcome(
        _invite(
          at: at,
          deliveryStatus: 'delivered',
          deliveredAt: DateTime.utc(2026, 12, 9, 5, 1),
        ),
      );
      expect(outcome.text, 'Delivered 09 Dec 2026, 10:46');
      expect(outcome.tone, AppActivityTone.ok);
    });

    test('sent but the phone never got it is flagged', () {
      final outcome = appInviteOutcome(
        _invite(at: at, deliveryStatus: 'failed'),
      );
      expect(outcome.text, 'Sent, phone did not receive it');
      expect(outcome.tone, AppActivityTone.bad);
    });

    test('sent with no delivery report is just sent', () {
      final outcome = appInviteOutcome(_invite(at: at));
      expect(outcome.text, 'Sent 09 Dec 2026, 10:45');
      expect(outcome.tone, AppActivityTone.ok);
    });

    test('queued and sending read as sending', () {
      for (final NotificationStatus status in <NotificationStatus>[
        NotificationStatus.queued,
        NotificationStatus.sending,
      ]) {
        final outcome = appInviteOutcome(_invite(at: at, status: status));
        expect(outcome.text, 'Sending...');
        expect(outcome.tone, AppActivityTone.idle);
      }
    });
  });

  group('the row', () {
    Future<void> pump(
      WidgetTester tester,
      Member member, {
      List<NotificationMessage> messages = const <NotificationMessage>[],
      FakeAppInviteRepository? invites,
    }) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(
              _FakeNotificationsRepository(messages),
            ),
            appInviteRepositoryProvider.overrideWithValue(
              invites ?? FakeAppInviteRepository(),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: MemberAppAccess(member: member),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a member never invited is offered the first invite', (
      tester,
    ) async {
      await pump(tester, _member());

      expect(find.text('Mobile app'), findsOneWidget);
      expect(find.text('Not invited yet'), findsOneWidget);
      expect(find.text('Invite to the app'), findsOneWidget);
      // No log to show yet.
      expect(find.text('App activity'), findsNothing);
    });

    testWidgets('an invited member is offered a new one, with the activity', (
      tester,
    ) async {
      await pump(
        tester,
        _member(invitedAt: DateTime.utc(2026, 12, 9, 5), invitedVia: 'sms'),
        messages: <NotificationMessage>[
          _invite(
            at: DateTime.utc(2026, 12, 9, 5),
            deliveryStatus: 'delivered',
            deliveredAt: DateTime.utc(2026, 12, 9, 5, 1),
          ),
        ],
      );

      expect(find.text('Invited 09 Dec 2026 by SMS'), findsOneWidget);
      expect(find.text('Send new invite'), findsOneWidget);
      expect(find.text('App activity'), findsOneWidget);
      expect(
        find.textContaining('Invite by SMS (download page)'),
        findsOneWidget,
      );
      expect(find.textContaining('Delivered 09 Dec 2026'), findsOneWidget);
    });

    testWidgets('the button opens the invite sheet for this member', (
      tester,
    ) async {
      final FakeAppInviteRepository invites = FakeAppInviteRepository();
      await pump(tester, _member(), invites: invites);

      await tester.tap(find.byKey(const ValueKey<String>('member-app-invite')));
      await tester.pumpAndSettle();

      expect(
        find.text('Sending makes a new PIN. Their old PIN stops working.'),
        findsOneWidget,
      );
      expect(invites.previews.first.memberId, 'm-1');
    });
  });
}
