// The Sending section as an owner uses it: short when closed, nothing written
// without being asked for, and a re-read that never eats what is being typed.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so the overrides list
// stays an untyped literal.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/sms_modem_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_sending_section.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_settings_panel.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

final DateTime _now = DateTime.utc(2026, 12, 11, 12);

class _FakeModems implements SmsModemRepository {
  int limit = 300;
  int reads = 0;
  final List<SmsRoute> routes = <SmsRoute>[];
  final List<Map<String, Object?>> updates = <Map<String, Object?>>[];
  final List<DeviceCommandKind> queued = <DeviceCommandKind>[];

  @override
  Future<List<SmsModemDevice>> listSmsModemDevices() async {
    reads++;
    return <SmsModemDevice>[
      SmsModemDevice(
        id: 'd-1',
        name: 'Front door',
        branchId: 'b-1',
        status: 'active',
        modem: SmsModemStatus(
          deviceId: 'd-1',
          enabled: true,
          paused: false,
          lastSeenAt: _now.subtract(const Duration(seconds: 20)),
          simState: 'READY',
          regState: 'home',
          csq: 18,
          dailyLimit: limit,
          lastError: '+CMS ERROR: 38',
        ),
      ),
    ];
  }

  @override
  Future<void> setSmsRoute(SmsRoute route) async => routes.add(route);

  @override
  Future<void> updateSmsModemSettings(
    String deviceId, {
    bool? enabled,
    int? dailyLimit,
    String? balanceUssd,
    int? sendGapSec,
    int? networkPauseMin,
  }) async {
    updates.add(<String, Object?>{
      'enabled': enabled,
      'dailyLimit': dailyLimit,
      'balanceUssd': balanceUssd,
      'sendGapSec': sendGapSec,
      'networkPauseMin': networkPauseMin,
    });
  }

  @override
  Future<DeviceCommand> queueDeviceCommand(
    String deviceId,
    DeviceCommandKind kind, {
    String? to,
    String? body,
  }) async {
    queued.add(kind);
    return DeviceCommand(
      id: 'c-1',
      kind: kind,
      status: DeviceCommandStatus.queued,
    );
  }

  @override
  Future<DeviceCommand?> readDeviceCommand(
    String commandId,
    DeviceCommandKind kind,
  ) async => DeviceCommand(
    id: commandId,
    kind: kind,
    status: DeviceCommandStatus.done,
    result: 'OK',
  );

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<_FakeModems> _pump(
  WidgetTester tester, {
  bool owner = true,
  bool canSend = true,
  Widget body = const SingleChildScrollView(child: SmsSendingSection()),
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final _FakeModems modems = _FakeModems();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        staffCapabilitiesProvider.overrideWithValue(<StaffCapability>{
          if (owner) StaffCapability.configureNotifications,
        }),
        smsModemRepositoryProvider.overrideWithValue(modems),
        smsRouteClockProvider.overrideWithValue(() => _now),
        smsSendingStatusProvider.overrideWith(
          (ref) async => SmsSendingStatus(
            route: SmsRoute.sim,
            canSend: canSend,
            simConfigured: canSend,
            simOffline: false,
          ),
        ),
        smsSendingSettingsProvider.overrideWith(
          (ref) async => const SmsSendingSettings(),
        ),
      ],
      child: MaterialApp(home: Scaffold(body: body)),
    ),
  );
  await tester.pumpAndSettle();
  return modems;
}

Finder _key(String key) => find.byKey(ValueKey<String>(key));

class _KeptPage extends StatefulWidget {
  const _KeptPage();

  @override
  State<_KeptPage> createState() => _KeptPageState();
}

class _KeptPageState extends State<_KeptPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return const SingleChildScrollView(child: SmsSendingSection());
  }
}

void main() {
  testWidgets('does not re-read from a tab that is only kept alive', (
    WidgetTester tester,
  ) async {
    final _FakeModems modems = await _pump(
      tester,
      body: const DefaultTabController(
        length: 2,
        child: Column(
          children: <Widget>[
            TabBar(
              tabs: <Widget>[
                Tab(text: 'Sending'),
                Tab(text: 'Other'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: <Widget>[_KeptPage(), SizedBox.shrink()],
              ),
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    final int away = modems.reads;
    await tester.pump(kSmsRefreshInterval);
    await tester.pumpAndSettle();
    expect(modems.reads, away);

    await tester.tap(find.text('Sending'));
    await tester.pumpAndSettle();
    await tester.pump(kSmsRefreshInterval);
    await tester.pumpAndSettle();
    expect(modems.reads, greaterThan(away));
  });

  testWidgets('is not there for anyone but the owner', (
    WidgetTester tester,
  ) async {
    final _FakeModems modems = await _pump(tester, owner: false);
    expect(find.byType(Text), findsNothing);
    expect(modems.reads, 0);
  });

  testWidgets('closed, it is the summary and well under a phone screen', (
    WidgetTester tester,
  ) async {
    await _pump(tester);

    expect(find.text('Front door'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('0 / 300'), findsOneWidget);
    expect(find.text('Last error: +CMS ERROR: 38'), findsOneWidget);
    expect(find.textContaining('No SIM is enabled'), findsNothing);
    expect(find.text('Operator'), findsNothing);
    expect(_key('sms-limit-d-1'), findsNothing);
    expect(
      tester.getSize(find.byType(SmsSendingSection)).height,
      lessThan(500),
    );

    await tester.tap(find.text('Last error: +CMS ERROR: 38'));
    await tester.pumpAndSettle();
    expect(find.textContaining('refused the SMS'), findsOneWidget);
  });

  testWidgets('warns when the chosen route cannot send', (
    WidgetTester tester,
  ) async {
    await _pump(tester, canSend: false);
    expect(find.textContaining('No SIM is enabled'), findsOneWidget);
  });

  testWidgets('switching the route asks first', (WidgetTester tester) async {
    final _FakeModems modems = await _pump(tester);

    await tester.tap(find.text('Gateway'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(modems.routes, isEmpty);

    await tester.tap(find.text('Gateway'));
    await tester.pumpAndSettle();
    await tester.tap(_key('sms-confirm'));
    await tester.pumpAndSettle();
    expect(modems.routes, <SmsRoute>[SmsRoute.gateway]);
  });

  testWidgets('a re-read keeps what is typed, and Save sends only that', (
    WidgetTester tester,
  ) async {
    final _FakeModems modems = await _pump(tester);
    await tester.tap(find.text('SIM settings'));
    await tester.pumpAndSettle();

    await tester.enterText(_key('sms-gap-d-1'), '60');
    modems.limit = 200;
    final int reads = modems.reads;
    await tester.pump(kSmsRefreshInterval);
    await tester.pumpAndSettle();
    expect(modems.reads, greaterThan(reads));
    expect(find.widgetWithText(TextField, '60'), findsOneWidget);
    expect(find.widgetWithText(TextField, '200'), findsOneWidget);

    await tester.ensureVisible(_key('sms-save-d-1'));
    await tester.tap(_key('sms-save-d-1'));
    await tester.pumpAndSettle();
    expect(modems.updates.single, <String, Object?>{
      'enabled': null,
      'dailyLimit': null,
      'balanceUssd': null,
      'sendGapSec': 60,
      'networkPauseMin': null,
    });
  });

  testWidgets('a refused value is not saved', (WidgetTester tester) async {
    final _FakeModems modems = await _pump(tester);
    await tester.tap(find.text('SIM settings'));
    await tester.pumpAndSettle();

    await tester.enterText(_key('sms-limit-d-1'), '5000');
    await tester.pump();
    await tester.ensureVisible(_key('sms-save-d-1'));
    await tester.tap(_key('sms-save-d-1'));
    await tester.pumpAndSettle();
    expect(find.text('At most 2000 a day'), findsOneWidget);
    expect(modems.updates, isEmpty);
  });

  testWidgets('turning the SIM off asks first', (WidgetTester tester) async {
    final _FakeModems modems = await _pump(tester);
    await tester.tap(find.text('SIM settings'));
    await tester.pumpAndSettle();

    await tester.tap(_key('sms-enabled-d-1'));
    await tester.pumpAndSettle();
    expect(modems.updates, isEmpty);
    await tester.tap(_key('sms-confirm'));
    await tester.pumpAndSettle();
    expect(modems.updates.single['enabled'], isFalse);
  });

  testWidgets('a command is followed until the device reports', (
    WidgetTester tester,
  ) async {
    final _FakeModems modems = await _pump(tester);

    await tester.tap(_key('sms-actions-d-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart SIM'));
    await tester.pumpAndSettle();
    expect(modems.queued, <DeviceCommandKind>[DeviceCommandKind.restartSim]);
    expect(find.text('Restart SIM · Waiting for the device'), findsOneWidget);

    // Nothing else can be queued while it runs.
    await tester.tap(_key('sms-actions-d-1'));
    await tester.pumpAndSettle();
    expect(find.text('Send test SMS'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Restart SIM · Done'), findsOneWidget);
  });

  testWidgets('restarting the device asks first', (WidgetTester tester) async {
    final _FakeModems modems = await _pump(tester);

    await tester.tap(_key('sms-actions-d-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart device'));
    await tester.pumpAndSettle();
    expect(find.text('Restart Front door?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(modems.queued, isEmpty);
  });
}
