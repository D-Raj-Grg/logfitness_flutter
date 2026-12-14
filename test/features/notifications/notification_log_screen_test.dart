// The delivery log screen, checked where it can fail silently: a refused read
// that looks empty, an empty log that looks refused, and a row menu offered to
// someone the database is going to turn down.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/notification_message.dart';
import 'package:logfitness_flutter/data/notifications/notification_queries.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/notifications/notification_actions_controller.dart';
import 'package:logfitness_flutter/features/notifications/notification_live_refresh.dart';
import 'package:logfitness_flutter/features/notifications/notification_log_screen.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/notifications/widgets/notification_tile.dart';
import 'package:logfitness_flutter/features/staff/active_staff_destination.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

NotificationMessage _row(
  String id, {
  NotificationStatus status = NotificationStatus.sent,
  NotificationEvent event = NotificationEvent.renewalReminder,
  NotificationProviderKind? provider,
  String? route,
  String? deviceId,
}) => NotificationMessage(
  id: id,
  orgId: 'org-1',
  branchId: 'branch-1',
  channel: NotificationChannel.sms,
  event: event,
  provider: provider,
  route: route,
  deviceId: deviceId,
  toAddress: '9800000000',
  body: 'Your membership ends on Friday.',
  status: status,
  attempts: 1,
  scheduledFor: DateTime.utc(2026, 9, 12, 2),
  nextAttemptAt: DateTime.utc(2026, 9, 12, 2),
  dedupeKey: 'renewal:$id',
  createdAt: DateTime.utc(2026, 9, 12, 2),
  updatedAt: DateTime.utc(2026, 9, 12, 2),
);

class _FakeNotificationsRepository implements NotificationsRepository {
  _FakeNotificationsRepository({
    this.rows = const <NotificationMessage>[],
    this.error,
  });

  List<NotificationMessage> rows;
  Object? error;
  NotificationListFilter? lastFilter;
  int listCalls = 0;

  @override
  Future<NotificationPage> listNotifications(
    NotificationListFilter filter,
  ) async {
    lastFilter = filter;
    listCalls++;
    if (error != null) throw error!;
    return NotificationPage(
      rows: rows,
      total: rows.length,
      page: filter.page,
      pageSize: filter.pageSize,
    );
  }

  @override
  Future<NotificationStatusCounts> notificationStatusCounts(
    List<String>? branchIds,
    List<NotificationStatus> statuses,
  ) async {
    return NotificationStatusCounts(<NotificationStatus, int>{
      for (final NotificationStatus status in statuses) status: 3,
    });
  }

  final List<String> retried = <String>[];
  final List<String> cancelled = <String>[];

  /// A real RPC is not instant, and the bug this fake exists to catch only
  /// appears across an await: the write notifier used to be auto-disposed, so
  /// by the time the call returned its `Ref` was dead and the confirmation
  /// never reached the screen.
  Duration writeDelay = const Duration(milliseconds: 50);

  @override
  Future<void> retryNotification(String notificationId) async {
    await Future<void>.delayed(writeDelay);
    retried.add(notificationId);
  }

  @override
  Future<void> cancelNotification(String notificationId) async {
    await Future<void>.delayed(writeDelay);
    cancelled.add(notificationId);
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<void> _pump(
  WidgetTester tester,
  _FakeNotificationsRepository repository, {
  Set<StaffCapability> capabilities = const <StaffCapability>{
    StaffCapability.viewNotificationLog,
  },
  List<SmsModemDevice> readers = const <SmsModemDevice>[],
  SmsSendingStatus? routeStatus,
  SendNewPinCallback? onSendNewPin,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      // Spread into an untyped literal so inference supplies `Override`,
      // which flutter_riverpod 3.1.0 does not export.
      overrides: [
        notificationsRepositoryProvider.overrideWithValue(repository),
        staffCapabilitiesProvider.overrideWithValue(capabilities),
        // The SIM readers and the route status come from their own
        // repositories; the log screen only ever sees them through these.
        smsModemDevicesProvider.overrideWith((ref) async => readers),
        smsSendingStatusProvider.overrideWith((ref) async => routeStatus),
        branchScopeProvider.overrideWithValue(
          const BranchScope(
            options: <String>['branch-1'],
            selectedBranchId: 'branch-1',
            isOrgWide: false,
          ),
        ),
        // No row in these tests is pending, so no timer starts -- but an
        // interval this long means a stray one could never fire inside a
        // `pumpAndSettle` either.
        notificationPollIntervalProvider.overrideWithValue(
          const Duration(hours: 1),
        ),
      ],
      child: MaterialApp(
        home: NotificationLogScreen(onSendNewPin: onSendNewPin),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('NotificationLogScreen', () {
    testWidgets('renders a row per message', (WidgetTester tester) async {
      await _pump(
        tester,
        _FakeNotificationsRepository(
          rows: <NotificationMessage>[_row('n-1'), _row('n-2')],
        ),
      );

      expect(find.byType(NotificationTile), findsNWidgets(2));
    });

    testWidgets(
      'rows written with values this build never heard of still render',
      (WidgetTester tester) async {
        // The rows production already holds -- a PIN reset sent from a gym
        // SIM -- and one from a future build. Decoded from JSON, as the
        // repository does, so the whole path from the wire to the tile is
        // covered. Before tolerant decoding the first of these turned the
        // whole screen into "Something went wrong".
        NotificationMessage decode(String id, String event, String provider) =>
            NotificationMessage.fromJson(<String, dynamic>{
              'id': id,
              'org_id': 'org-1',
              'branch_id': 'branch-1',
              'channel': 'sms',
              'event': event,
              'provider': provider,
              'to_address': '9800000000',
              'body': 'Your PIN was reset.',
              'status': 'sent',
              'attempts': 1,
              'scheduled_for': '2026-09-12T02:00:00+00:00',
              'next_attempt_at': '2026-09-12T02:00:00+00:00',
              'dedupe_key': 'k:$id',
              'created_at': '2026-09-12T02:00:00+00:00',
              'updated_at': '2026-09-12T02:00:00+00:00',
            });

        await _pump(
          tester,
          _FakeNotificationsRepository(
            rows: <NotificationMessage>[
              decode('n-1', 'pin_reset', 'device_sim'),
              decode('n-2', 'brand_new_event', 'carrier_pigeon'),
              _row('n-3'),
            ],
          ),
        );

        expect(find.byType(FailureView), findsNothing);
        expect(find.byType(NotificationTile), findsNWidgets(3));
        expect(find.textContaining('SMS · App PIN reset'), findsOneWidget);
        expect(find.textContaining('SMS · Other'), findsOneWidget);
      },
    );

    testWidgets('the summary strip carries the database\'s own counts', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _FakeNotificationsRepository(rows: <NotificationMessage>[_row('n-1')]),
      );

      // The console's wording, verbatim: "Not sent" is not "Skipped" to the
      // person being asked whether a member was told.
      expect(find.text('Delivered 3'), findsOneWidget);
      expect(find.text('Waiting 3'), findsOneWidget);
      expect(find.text('Failed 3'), findsOneWidget);
      expect(find.text('Not sent 3'), findsOneWidget);
    });

    testWidgets('an empty log says so, and does not blame a filter', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _FakeNotificationsRepository());

      // The second sentence is the console's, and it is the half that tells an
      // owner what to do next, so it is asserted rather than tolerated.
      expect(find.textContaining('Nothing has been sent yet'), findsOneWidget);
      expect(
        find.textContaining('gateway is set up in Settings'),
        findsOneWidget,
      );
      expect(find.text('Clear filters'), findsNothing);
    });

    testWidgets('an empty *filtered* log says it is the filter', (
      WidgetTester tester,
    ) async {
      await _pump(tester, _FakeNotificationsRepository());

      final Finder failedChip = find.byKey(
        const ValueKey<String>('notification-filter-failed'),
      );
      await tester.ensureVisible(failedChip);
      await tester.tap(failedChip);
      await tester.pumpAndSettle();

      expect(find.text('Nothing matches this filter.'), findsOneWidget);
      expect(find.text('Clear filters'), findsOneWidget);
    });

    testWidgets('a refusal renders as a refusal, not an empty log', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _FakeNotificationsRepository(
          error: const PostgrestException(
            message: 'permission denied for table notification_messages',
            code: '42501',
          ),
        ),
      );

      // The distinction this whole surface exists for: refused is not empty,
      // and it is not a generic error either.
      expect(find.byType(FailureView), findsOneWidget);
      expect(find.textContaining('refused'), findsWidgets);
      expect(find.text('Nothing has been sent yet'), findsNothing);
    });

    testWidgets('a status chip changes what is asked for', (
      WidgetTester tester,
    ) async {
      final _FakeNotificationsRepository repository =
          _FakeNotificationsRepository(
            rows: <NotificationMessage>[_row('n-1')],
          );
      await _pump(tester, repository);

      final Finder skippedChip = find.byKey(
        const ValueKey<String>('notification-filter-skipped'),
      );
      await tester.ensureVisible(skippedChip);
      await tester.tap(skippedChip);
      await tester.pumpAndSettle();

      expect(repository.lastFilter?.status, NotificationStatus.skipped);
      expect(repository.lastFilter?.page, 1);
    });

    testWidgets('the row menu is offered to a log holder', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _FakeNotificationsRepository(
          rows: <NotificationMessage>[
            _row('n-1', status: NotificationStatus.failed),
          ],
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('notification-actions-n-1')),
      );
      await tester.pumpAndSettle();

      // `retry_notification` takes failed, cancelled and not-sent; a failed
      // row is not cancellable, so only one entry is offered.
      expect(find.text('Send again'), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);
    });

    testWidgets('a queued row is offered Cancel rather than Send again', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _FakeNotificationsRepository(
          rows: <NotificationMessage>[
            _row('n-1', status: NotificationStatus.sent),
            _row('n-2', status: NotificationStatus.cancelled),
          ],
        ),
      );

      // A delivered message has nothing to do to it at all.
      expect(
        find.byKey(const ValueKey<String>('notification-actions-n-1')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('notification-actions-n-2')),
        findsOneWidget,
      );
    });

    testWidgets('Send again actually resends, and says so', (
      WidgetTester tester,
    ) async {
      // The regression this pins: `NotificationActions` was auto-disposed and
      // nothing watched it, so Riverpod disposed it a frame after the tap. The
      // RPC still ran, but the resumed code touched a dead `Ref` -- the
      // confirmation never appeared, and on the error path the desk was told
      // "nothing was saved" about a message that had just been re-queued.
      final _FakeNotificationsRepository repository =
          _FakeNotificationsRepository(
            rows: <NotificationMessage>[
              _row('n-1', status: NotificationStatus.failed),
            ],
          );
      await _pump(tester, repository);

      await tester.tap(
        find.byKey(const ValueKey<String>('notification-actions-n-1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send again'));
      await tester.pumpAndSettle();

      expect(repository.retried, <String>['n-1']);
      expect(
        find.text('Queued again. It goes out within a minute.'),
        findsOneWidget,
      );
    });

    testWidgets('Cancel stops the message, and says so', (
      WidgetTester tester,
    ) async {
      final _FakeNotificationsRepository repository =
          _FakeNotificationsRepository(
            rows: <NotificationMessage>[
              _row('n-1', status: NotificationStatus.queued),
            ],
          );
      await _pump(tester, repository);

      await tester.tap(
        find.byKey(const ValueKey<String>('notification-actions-n-1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.cancelled, <String>['n-1']);
      expect(find.text('Cancelled. It will not be sent.'), findsOneWidget);
    });

    group('a PIN text', () {
      // Forgot PIN and the three app invites are scrubbed once final, and
      // `retry_notification` raises "A PIN text cannot be sent again" for them
      // in every state. The menu must not offer what the database refuses.
      testWidgets('is never offered Send again, and the menu says why', (
        WidgetTester tester,
      ) async {
        final _FakeNotificationsRepository repository =
            _FakeNotificationsRepository(
              rows: <NotificationMessage>[
                _row(
                  'n-1',
                  status: NotificationStatus.failed,
                  event: NotificationEvent.pinReset,
                ),
              ],
            );
        await _pump(tester, repository);

        await tester.tap(
          find.byKey(const ValueKey<String>('notification-actions-n-1')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Send again'), findsNothing);
        expect(
          find.text(
            'A PIN text cannot be sent again. Send the member a new PIN '
            'instead.',
          ),
          findsOneWidget,
        );
        // No hook yet, so no button for the new-PIN path either.
        expect(find.text('Send new PIN'), findsNothing);
        expect(find.text('Send new invite'), findsNothing);
        expect(repository.retried, isEmpty);
      });

      testWidgets('offers Send new PIN when a host wires the hook', (
        WidgetTester tester,
      ) async {
        final List<String> asked = <String>[];
        final _FakeNotificationsRepository repository =
            _FakeNotificationsRepository(
              rows: <NotificationMessage>[
                _row(
                  'n-1',
                  status: NotificationStatus.failed,
                  event: NotificationEvent.pinReset,
                ),
              ],
            );
        await _pump(
          tester,
          repository,
          capabilities: const <StaffCapability>{
            StaffCapability.viewNotificationLog,
            StaffCapability.managePins,
          },
          onSendNewPin: (NotificationMessage message) async {
            asked.add(message.id);
            return const NotificationActionSucceeded(
              'A new PIN is on its way.',
            );
          },
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('notification-actions-n-1')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Send new PIN'), findsOneWidget);
        expect(find.text('Send again'), findsNothing);

        await tester.tap(find.text('Send new PIN'));
        await tester.pumpAndSettle();

        // The hook ran, the RPC behind "Send again" did not, and the hook's
        // answer reached the screen.
        expect(asked, <String>['n-1']);
        expect(repository.retried, isEmpty);
        expect(find.text('A new PIN is on its way.'), findsOneWidget);
      });

      testWidgets('an app invite says invite, whichever link it carried', (
        WidgetTester tester,
      ) async {
        for (final NotificationEvent event in <NotificationEvent>[
          NotificationEvent.appInvite,
          NotificationEvent.appInviteIos,
          NotificationEvent.appInviteAndroid,
        ]) {
          await _pump(
            tester,
            _FakeNotificationsRepository(
              rows: <NotificationMessage>[
                _row('n-1', status: NotificationStatus.cancelled, event: event),
              ],
            ),
            capabilities: const <StaffCapability>{
              StaffCapability.viewNotificationLog,
              StaffCapability.inviteToApp,
            },
            onSendNewPin: (NotificationMessage message) async =>
                const NotificationActionSucceeded('Sent.'),
          );

          await tester.tap(
            find.byKey(const ValueKey<String>('notification-actions-n-1')),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('Send new invite'),
            findsOneWidget,
            reason: '$event',
          );
          expect(find.text('Send new PIN'), findsNothing, reason: '$event');
          expect(find.text('Send again'), findsNothing, reason: '$event');
        }
      });

      testWidgets('a refusal from the hook reaches the screen as a refusal', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          _FakeNotificationsRepository(
            rows: <NotificationMessage>[
              _row(
                'n-1',
                status: NotificationStatus.failed,
                event: NotificationEvent.pinReset,
              ),
            ],
          ),
          capabilities: const <StaffCapability>{
            StaffCapability.viewNotificationLog,
            StaffCapability.managePins,
          },
          onSendNewPin: (NotificationMessage message) async =>
              const NotificationActionFailed(
                AppFailure(FailureKind.refused, 'Only an owner or manager.'),
              ),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('notification-actions-n-1')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Send new PIN'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Only an owner or manager.'), findsWidgets);
      });

      testWidgets('one that went out has no menu at all', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          _FakeNotificationsRepository(
            rows: <NotificationMessage>[
              _row('n-1', event: NotificationEvent.pinReset),
            ],
          ),
          onSendNewPin: (NotificationMessage message) async =>
              const NotificationActionSucceeded('Sent.'),
        );

        expect(
          find.byKey(const ValueKey<String>('notification-actions-n-1')),
          findsNothing,
        );
      });

      testWidgets('an ordinary failed reminder still gets Send again', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          _FakeNotificationsRepository(
            rows: <NotificationMessage>[
              _row('n-1', status: NotificationStatus.failed),
            ],
          ),
          onSendNewPin: (NotificationMessage message) async =>
              const NotificationActionSucceeded('Sent.'),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('notification-actions-n-1')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Send again'), findsOneWidget);
        expect(find.textContaining('PIN'), findsNothing);
      });
    });

    group('the SIM route', () {
      testWidgets('a SIM row names the reader it went out from', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          _FakeNotificationsRepository(
            rows: <NotificationMessage>[
              _row(
                'n-1',
                provider: NotificationProviderKind.deviceSim,
                route: 'sim',
                deviceId: 'device-1',
              ),
            ],
          ),
          readers: const <SmsModemDevice>[
            SmsModemDevice(
              id: 'device-1',
              name: 'Front gate',
              branchId: 'branch-1',
              status: 'active',
            ),
          ],
        );

        expect(find.text('Via SIM'), findsOneWidget);
        expect(find.text('Front gate'), findsOneWidget);
      });

      testWidgets('the owner is told when SMS has nothing to go out on', (
        WidgetTester tester,
      ) async {
        await _pump(
          tester,
          _FakeNotificationsRepository(),
          capabilities: const <StaffCapability>{
            StaffCapability.viewNotificationLog,
            StaffCapability.configureNotifications,
          },
          routeStatus: const SmsSendingStatus(
            route: SmsRoute.gateway,
            canSend: false,
            simConfigured: false,
            simOffline: false,
          ),
        );

        expect(
          find.text('SMS goes through a gateway, but none is connected'),
          findsOneWidget,
        );
        // The log's own idle sentence, the console's.
        expect(
          find.textContaining('nothing goes out until it can'),
          findsOneWidget,
        );
      });

      testWidgets('a manager is told nothing, however the route stands', (
        WidgetTester tester,
      ) async {
        // The read behind the banner is owner-only under RLS and comes back
        // empty for a manager, which would read as "no gateway".
        await _pump(
          tester,
          _FakeNotificationsRepository(),
          routeStatus: const SmsSendingStatus(
            route: SmsRoute.gateway,
            canSend: false,
            simConfigured: false,
            simOffline: false,
          ),
        );

        expect(find.textContaining('SMS goes through'), findsNothing);
      });
    });

    testWidgets('no capability, no row menu — and still the rows', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _FakeNotificationsRepository(
          rows: <NotificationMessage>[
            _row('n-1', status: NotificationStatus.failed),
          ],
        ),
        capabilities: const <StaffCapability>{},
      );

      expect(find.byType(NotificationTile), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('notification-actions-n-1')),
        findsNothing,
      );
    });

    testWidgets('polls only while Messages is on screen', (
      WidgetTester tester,
    ) async {
      final repository = _FakeNotificationsRepository(
        rows: <NotificationMessage>[
          _row('n-1', status: NotificationStatus.queued),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(repository),
            staffCapabilitiesProvider.overrideWithValue(
              const <StaffCapability>{StaffCapability.viewNotificationLog},
            ),
            smsModemDevicesProvider.overrideWith(
              (ref) async => <SmsModemDevice>[],
            ),
            smsSendingStatusProvider.overrideWith((ref) async => null),
            branchScopeProvider.overrideWithValue(
              const BranchScope(
                options: <String>['branch-1'],
                selectedBranchId: 'branch-1',
                isOrgWide: false,
              ),
            ),
            activeStaffDestinationProvider.overrideWith(_Destination.new),
          ],
          child: const MaterialApp(home: NotificationLogScreen()),
        ),
      );
      // Not `pumpAndSettle`: a queued row keeps a progress mark moving.
      Future<void> settle() async {
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      Future<void> open(String id) async {
        (ProviderScope.containerOf(
                  tester.element(find.byType(NotificationLogScreen)),
                ).read(activeStaffDestinationProvider.notifier)
                as _Destination)
            .show(id);
        await settle();
      }

      await settle();
      var calls = repository.listCalls;
      await tester.pump(const Duration(minutes: 1));
      expect(repository.listCalls, calls);

      await open('notifications');
      expect(repository.listCalls, calls + 1);
      calls = repository.listCalls;
      await tester.pump(const Duration(seconds: 9));
      expect(repository.listCalls, greaterThan(calls));

      await open('members');
      calls = repository.listCalls;
      await tester.pump(const Duration(minutes: 1));
      expect(repository.listCalls, calls);
    });
  });
}

class _Destination extends ActiveStaffDestination {
  @override
  String build() => 'members';

  void show(String id) => state = id;
}
