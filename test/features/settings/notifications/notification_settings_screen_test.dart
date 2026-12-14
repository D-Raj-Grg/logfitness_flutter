// The three tabs, the collapsed gateways on each route, and the test send.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/data/notifications/notification_rule.dart';
import 'package:logfitness_flutter/data/notifications/notification_template.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_modem_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_screen.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

class _FakeRepository implements NotificationsRepository {
  _FakeRepository({this.gateways = const <NotificationProvider>[]});

  final List<NotificationProvider> gateways;
  final List<String> sent = <String>[];

  @override
  Future<List<NotificationProvider>> listNotificationProviders() async =>
      gateways;

  @override
  Future<bool> notificationHasCredential(String id) async => true;

  @override
  Future<List<NotificationRule>> listNotificationRules() async =>
      const <NotificationRule>[];

  @override
  Future<String> orgNotificationLocale(String orgId) async => 'en';

  @override
  Future<NotificationTemplatePreview?> previewNotificationTemplate(
    String orgId,
    NotificationEvent event,
    NotificationChannel channel,
    String locale,
  ) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #enqueueNotification) {
      sent.add(invocation.namedArguments[#body] as String);
      return Future<String>.value('message-1');
    }
    throw UnimplementedError('${invocation.memberName} is not faked');
  }
}

class _FakeModems implements SmsModemRepository {
  _FakeModems(this.devices);

  final List<SmsModemDevice> devices;

  @override
  Future<List<SmsModemDevice>> listSmsModemDevices() async => devices;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

NotificationProvider _sms({bool isActive = true}) => NotificationProvider(
  id: 'gw-1',
  orgId: 'org-1',
  channel: NotificationChannel.sms,
  provider: NotificationProviderKind.sparrowSms,
  senderId: 'GYM',
  isActive: isActive,
  createdAt: DateTime.utc(2026, 9, 1),
  updatedAt: DateTime.utc(2026, 9, 1),
);

const SmsModemDevice _sim = SmsModemDevice(
  id: 'd-1',
  name: 'Front door',
  branchId: 'branch-1',
  status: 'active',
  modem: SmsModemStatus(deviceId: 'd-1', enabled: true, paused: false),
);

Future<void> _pump(
  WidgetTester tester,
  _FakeRepository repository, {
  SmsRoute route = SmsRoute.gateway,
  List<SmsModemDevice> modems = const <SmsModemDevice>[],
  bool owner = true,
  Size size = const Size(400, 3000),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        notificationsRepositoryProvider.overrideWithValue(repository),
        smsModemRepositoryProvider.overrideWithValue(_FakeModems(modems)),
        smsSendingStatusProvider.overrideWith(
          (Ref ref) async => SmsSendingStatus(
            route: route,
            canSend: true,
            simConfigured: modems.isNotEmpty,
            simOffline: false,
          ),
        ),
        staffDisplayProvider.overrideWith(
          (Ref ref) async => const CurrentStaff(
            staffId: 'staff-1',
            orgId: 'org-1',
            orgName: 'Iron House',
            fullName: 'Asha',
            email: 'a@example.com',
            role: StaffRole.owner,
            branchIds: <String>['branch-1'],
          ),
        ),
        claimsProvider.overrideWithValue(
          const AppClaims(
            orgId: 'org-1',
            branchIds: <String>['branch-1'],
            staffRole: StaffRole.owner,
            staffId: 'staff-1',
          ),
        ),
        staffCapabilitiesProvider.overrideWithValue(
          owner
              ? const <StaffCapability>{StaffCapability.configureNotifications}
              : const <StaffCapability>{},
        ),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        builder: (BuildContext context, Widget? child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const NotificationSettingsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _key(String key) => find.byKey(ValueKey<String>(key));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _sendTest(WidgetTester tester) async {
  await tester.enterText(_key('gateway-test-to'), '9800000000');
  await _tap(tester, _key('gateway-send-test'));
}

void main() {
  testWidgets('three tabs, and no more than the owner may see', (tester) async {
    await _pump(tester, _FakeRepository());
    expect(find.text('Sending'), findsOne);
    expect(find.text('Automatic messages'), findsOne);
    expect(find.text('Wording'), findsOne);

    await _pump(tester, _FakeRepository(), owner: false);
    expect(find.text('Sending'), findsNothing);
    expect(
      find.text('Only an owner can change how this gym sends messages.'),
      findsOne,
    );
  });

  testWidgets('gateway route: SMS is open, and a new one offers only setup', (
    tester,
  ) async {
    await _pump(tester, _FakeRepository());

    expect(_key('gateway-picker-sms'), findsOne);
    expect(_key('gateway-picker-viber'), findsNothing);
    expect(find.text('Not set up'), findsNWidgets(3));
    expect(_key('gateway-save'), findsOne);
    expect(_key('gateway-active'), findsNothing);
    expect(_key('gateway-test-to'), findsNothing);
    expect(_key('gateway-overflow'), findsNothing);
    // The explanation is a tap away.
    expect(find.textContaining('credits and sender IDs'), findsNothing);
    await _tap(tester, find.byTooltip('About: Gateways'));
    expect(find.textContaining('credits and sender IDs'), findsOne);
  });

  testWidgets('a saved gateway keeps the destructive actions in a menu', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepository(gateways: <NotificationProvider>[_sms()]),
    );

    expect(find.text('Connected'), findsOne);
    expect(_key('gateway-active'), findsOne);
    expect(find.text('Remove this gateway'), findsNothing);
    await _tap(tester, _key('gateway-overflow'));
    expect(find.text('Clear the token'), findsOne);
    expect(find.text('Remove this gateway'), findsOne);
  });

  testWidgets('SIM route: the gateways sit behind one closed row', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepository(),
      route: SmsRoute.sim,
      modems: <SmsModemDevice>[_sim],
    );

    expect(find.text('Paid gateways'), findsOne);
    expect(find.text('SMS: not used while SMS go through the SIM'), findsOne);
    expect(_key('channel-tab-sms'), findsNothing);

    await _tap(tester, find.text('Paid gateways'));
    expect(_key('channel-tab-sms'), findsOne);
    expect(_key('gateway-picker-sms'), findsNothing);
  });

  testWidgets('the test message names the gym', (tester) async {
    final _FakeRepository repository = _FakeRepository(
      gateways: <NotificationProvider>[_sms()],
    );
    await _pump(tester, repository);
    await _sendTest(tester);

    expect(
      repository.sent.single,
      'Test message from Iron House. If you are reading it, the gateway works.',
    );
    expect(find.textContaining('watch the Notifications log'), findsOne);
  });

  testWidgets('a paused gateway may test through the SIM, or not at all', (
    tester,
  ) async {
    for (final List<SmsModemDevice> modems in <List<SmsModemDevice>>[
      <SmsModemDevice>[_sim],
      <SmsModemDevice>[],
    ]) {
      final _FakeRepository repository = _FakeRepository(
        gateways: <NotificationProvider>[_sms(isActive: false)],
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await _pump(tester, repository, modems: modems);
      await _sendTest(tester);

      expect(repository.sent.length, modems.length);
    }
  });

  testWidgets('fits 320 points at text scale 1.3', (tester) async {
    await _pump(
      tester,
      _FakeRepository(gateways: <NotificationProvider>[_sms()]),
      size: const Size(320, 640),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
    await _tap(tester, _key('notifications-tab-messages'));
    await _tap(tester, _key('notifications-tab-wording'));
    expect(tester.takeException(), isNull);
  });
}
