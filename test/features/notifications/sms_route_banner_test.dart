// The route banner and the providers behind it.
//
// The banner is the one place the log tells an owner *why* nothing is going
// out, so the cases that matter are the ones where saying the wrong thing is
// worse than saying nothing: a manager (whose gateway read is empty by RLS,
// not by fact), a SIM that is merely away, and a read that failed.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides list
// stays an untyped literal (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_modem_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/notifications/widgets/sms_route_banner.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

const Set<StaffCapability> _owner = <StaffCapability>{
  StaffCapability.viewNotificationLog,
  StaffCapability.configureNotifications,
};
const Set<StaffCapability> _manager = <StaffCapability>{
  StaffCapability.viewNotificationLog,
};

const String _idle = 'Reminders are worked out but wait.';

Future<void> _pump(
  WidgetTester tester, {
  required Future<SmsSendingStatus?> Function() status,
  Set<StaffCapability> capabilities = _owner,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        staffCapabilitiesProvider.overrideWithValue(capabilities),
        smsSendingStatusProvider.overrideWith((ref) => status()),
      ],
      child: const MaterialApp(
        home: Scaffold(body: SmsRouteBanner(idle: _idle)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

SmsSendingStatus _status({
  SmsRoute route = SmsRoute.sim,
  bool canSend = true,
  bool simConfigured = true,
  bool simOffline = false,
  DateTime? since,
}) => SmsSendingStatus(
  route: route,
  canSend: canSend,
  simConfigured: simConfigured,
  simOffline: simOffline,
  simOfflineSince: since,
);

void main() {
  group('SmsRouteBanner', () {
    testWidgets('says nothing when SMS can send', (WidgetTester tester) async {
      for (final SmsRoute route in SmsRoute.values) {
        await _pump(tester, status: () async => _status(route: route));
        expect(find.byType(Text), findsNothing, reason: '$route');
      }
    });

    testWidgets('the SIM being away is a quiet line, with the time', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        // 08:15 on the gym's wall clock (+05:45).
        status: () async =>
            _status(simOffline: true, since: DateTime.utc(2026, 12, 10, 2, 30)),
      );

      expect(
        find.text(
          'SIM offline since 08:15. Messages wait and send when it is back.',
        ),
        findsOneWidget,
      );
      // Not the alarm: messages wait for the SIM and go out when it is back.
      expect(
        find.byKey(const ValueKey<String>('sms-route-cannot-send')),
        findsNothing,
      );
    });

    testWidgets('a SIM that has never been heard from says so, without a time', (
      WidgetTester tester,
    ) async {
      await _pump(tester, status: () async => _status(simOffline: true));

      expect(
        find.text(
          'The SIM has not come online yet. Messages wait and send when it is '
          'back.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the SIM route with no modem set up is the headline', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        status: () async => _status(canSend: false, simConfigured: false),
      );

      expect(
        find.text('SMS goes through the SIM, but no SIM modem is set up'),
        findsOneWidget,
      );
      expect(find.text(_idle), findsOneWidget);
    });

    testWidgets('the gateway route with no gateway is the other headline', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        status: () async => _status(route: SmsRoute.gateway, canSend: false),
      );

      expect(
        find.text('SMS goes through a gateway, but none is connected'),
        findsOneWidget,
      );
      expect(find.text(_idle), findsOneWidget);
    });

    testWidgets('a manager sees nothing, and the read is never made', (
      WidgetTester tester,
    ) async {
      // `notification_providers` reads empty for a manager. The status derived
      // from it would claim a gym with three gateways has none.
      int reads = 0;
      await _pump(
        tester,
        capabilities: _manager,
        status: () async {
          reads++;
          return _status(route: SmsRoute.gateway, canSend: false);
        },
      );

      expect(find.byType(Text), findsNothing);
      expect(reads, 0);
    });

    testWidgets(
      'a failed read draws nothing rather than taking the page down',
      (WidgetTester tester) async {
        await _pump(
          tester,
          status: () async => throw StateError('network down'),
        );

        expect(find.byType(Text), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a guessed route is not worded as fact', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        status: () async => const SmsSendingStatus(
          route: SmsRoute.sim,
          routeGuessed: true,
          canSend: false,
          simConfigured: false,
          simOffline: false,
        ),
      );

      expect(find.byType(Text), findsNothing);
    });

    testWidgets('an unknown org draws nothing', (WidgetTester tester) async {
      await _pump(tester, status: () async => null);

      expect(find.byType(Text), findsNothing);
    });
  });

  group('smsSendingStatusProvider', () {
    test(
      'asks for the status with the modems judged online right now',
      () async {
        final _FakeNotifications notifications = _FakeNotifications();
        final DateTime now = DateTime.utc(2026, 12, 10, 12);
        final ProviderContainer container = ProviderContainer(
          overrides: [
            claimsProvider.overrideWithValue(
              const AppClaims(orgId: 'org-1', branchIds: <String>[]),
            ),
            notificationsRepositoryProvider.overrideWithValue(notifications),
            smsModemRepositoryProvider.overrideWithValue(
              _FakeModems(<SmsModemDevice>[
                SmsModemDevice(
                  id: 'device-1',
                  name: 'Front gate',
                  branchId: 'branch-1',
                  status: 'active',
                  modem: SmsModemStatus(
                    deviceId: 'device-1',
                    enabled: true,
                    paused: false,
                    lastSeenAt: now.subtract(const Duration(seconds: 20)),
                    simState: 'READY',
                    regState: 'home',
                  ),
                ),
              ]),
            ),
            smsRouteClockProvider.overrideWithValue(() => now),
          ],
        );
        addTearDown(container.dispose);
        container.listen(smsSendingStatusProvider, (_, _) {});

        final SmsSendingStatus? status = await container.read(
          smsSendingStatusProvider.future,
        );

        expect(status, same(_FakeNotifications.answer));
        expect(notifications.orgId, 'org-1');
        expect(notifications.simOnline, isTrue);
        expect(notifications.modemCount, 1);
      },
    );

    test('a failed device read is the same as having none', () async {
      // The console's `.catch(() => [])`: the hint must not die over devices.
      final _FakeNotifications notifications = _FakeNotifications();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          claimsProvider.overrideWithValue(
            const AppClaims(orgId: 'org-1', branchIds: <String>[]),
          ),
          notificationsRepositoryProvider.overrideWithValue(notifications),
          smsModemRepositoryProvider.overrideWithValue(
            _FakeModems(const <SmsModemDevice>[], fail: true),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(smsSendingStatusProvider, (_, _) {});

      await container.read(smsSendingStatusProvider.future);

      expect(notifications.modemCount, 0);
      expect(notifications.simOnline, isFalse);
    });

    test('a failed gateway read is an error, not an invented status', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: [
          claimsProvider.overrideWithValue(
            const AppClaims(orgId: 'org-1', branchIds: <String>[]),
          ),
          notificationsRepositoryProvider.overrideWithValue(
            _FakeNotifications(failProviders: true),
          ),
          smsModemRepositoryProvider.overrideWithValue(
            _FakeModems(const <SmsModemDevice>[]),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(smsSendingStatusProvider, (_, _) {});

      await expectLater(
        container.read(smsSendingStatusProvider.future),
        throwsA(isA<StateError>()),
      );
    });

    test('no org claim, no status', () async {
      final ProviderContainer container = ProviderContainer(
        overrides: [claimsProvider.overrideWithValue(null)],
      );
      addTearDown(container.dispose);
      container.listen(smsSendingStatusProvider, (_, _) {});

      expect(await container.read(smsSendingStatusProvider.future), isNull);
    });

    test(
      'reader names are keyed by device id, and empty before the read',
      () async {
        final ProviderContainer container = ProviderContainer(
          overrides: [
            smsModemRepositoryProvider.overrideWithValue(
              _FakeModems(const <SmsModemDevice>[
                SmsModemDevice(
                  id: 'device-1',
                  name: 'Front gate',
                  branchId: 'branch-1',
                  status: 'active',
                ),
              ]),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.listen(smsModemNamesProvider, (_, _) {});

        expect(container.read(smsModemNamesProvider), isEmpty);
        await container.read(smsModemDevicesProvider.future);
        expect(container.read(smsModemNamesProvider), <String, String>{
          'device-1': 'Front gate',
        });
      },
    );
  });
}

class _FakeNotifications implements NotificationsRepository {
  _FakeNotifications({this.failProviders = false});

  static const SmsSendingStatus answer = SmsSendingStatus(
    route: SmsRoute.sim,
    canSend: true,
    simConfigured: true,
    simOffline: false,
  );

  final bool failProviders;
  String? orgId;
  bool? simOnline;
  int? modemCount;

  @override
  Future<List<NotificationProvider>> listNotificationProviders() async {
    if (failProviders) throw StateError('gateways unreadable');
    return const <NotificationProvider>[];
  }

  @override
  Future<SmsSendingStatus> getSmsSendingStatus(
    String orgId, {
    required List<NotificationProvider> providers,
    required List<SmsModemDevice> modems,
    required bool simOnline,
  }) async {
    this.orgId = orgId;
    this.simOnline = simOnline;
    modemCount = modems.length;
    return answer;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeModems implements SmsModemRepository {
  _FakeModems(this.devices, {this.fail = false});

  final List<SmsModemDevice> devices;
  final bool fail;

  @override
  Future<List<SmsModemDevice>> listSmsModemDevices() async {
    if (fail) throw StateError('devices unreadable');
    return devices;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}
