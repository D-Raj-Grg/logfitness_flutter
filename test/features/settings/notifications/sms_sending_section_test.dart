// The Sending section as an owner uses it: short when closed, nothing written
// without being asked for, and a re-read that never eats what is being typed.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so the overrides list
// stays an untyped literal.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/sms_modem_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_modem_card.dart';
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

  /// What a poll finds, and how many there have been.
  DeviceCommandStatus commandStatus = DeviceCommandStatus.done;
  int polls = 0;
  DateTime now = _now;

  /// What a poll finds for a test SMS, when it differs from [commandStatus].
  DeviceCommandStatus? testStatus;
  Duration seenAgo = const Duration(seconds: 20);

  /// The test SMS the server still holds, and whether queueing loses its reply.
  DeviceCommand? pending;
  Completer<void>? pendingGate;
  bool loseReply = false;
  bool failPendingRead = false;

  @override
  Future<DeviceCommand?> readPendingTestSms(String deviceId) async {
    await pendingGate?.future;
    if (failPendingRead) throw Exception('offline');
    return pending;
  }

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
          lastSeenAt: _now.subtract(seenAgo),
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
    if (loseReply) {
      pending = DeviceCommand(
        id: 'c-1',
        kind: kind,
        status: DeviceCommandStatus.queued,
      );
      throw const AppFailure(FailureKind.offline, 'Offline');
    }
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
  ) async {
    polls++;
    final DeviceCommandStatus status = kind == DeviceCommandKind.testSms
        ? testStatus ?? commandStatus
        : commandStatus;
    return DeviceCommand(
      id: commandId,
      kind: kind,
      status: status,
      result: status == DeviceCommandStatus.done ? 'OK' : null,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<_FakeModems> _pump(
  WidgetTester tester, {
  _FakeModems? fake,
  bool owner = true,
  bool canSend = true,
  bool routeGuessed = false,
  Widget body = const SingleChildScrollView(child: SmsSendingSection()),
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final _FakeModems modems = fake ?? _FakeModems();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        staffCapabilitiesProvider.overrideWithValue(<StaffCapability>{
          if (owner) StaffCapability.configureNotifications,
        }),
        smsModemRepositoryProvider.overrideWithValue(modems),
        smsRouteClockProvider.overrideWithValue(() => modems.now),
        smsSendingStatusProvider.overrideWith(
          (ref) async => SmsSendingStatus(
            route: SmsRoute.sim,
            canSend: canSend,
            simConfigured: canSend,
            simOffline: false,
            routeGuessed: routeGuessed,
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

/// Opens the SIM actions, reads "Send test SMS" and closes them again.
Future<bool> _canSendTest(WidgetTester tester) async {
  await tester.tap(_key('sms-actions-d-1'));
  await tester.pumpAndSettle();
  final bool enabled = tester
      .widget<PopupMenuItem<DeviceCommandKind>>(
        find.widgetWithText(PopupMenuItem<DeviceCommandKind>, 'Send test SMS'),
      )
      .enabled;
  await tester.tapAt(const Offset(5, 5));
  await tester.pumpAndSettle();
  return enabled;
}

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

  testWidgets('a guessed route is not shown as the owner\'s choice', (
    WidgetTester tester,
  ) async {
    await _pump(tester, routeGuessed: true);
    expect(find.byType(SegmentedButton<SmsRoute>), findsNothing);
    expect(find.text('Could not read how SMS is sent.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a test SMS is followed until it is final, however long', (
    WidgetTester tester,
  ) async {
    final _FakeModems modems = await _pump(tester);
    modems.commandStatus = DeviceCommandStatus.queued;
    await tester.tap(_key('sms-actions-d-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send test SMS'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9812345678');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Send test'));
    await tester.pumpAndSettle();
    expect(modems.queued, <DeviceCommandKind>[DeviceCommandKind.testSms]);

    for (int i = 0; i < kSmsCommandPollMax; i++) {
      await tester.pump(kSmsCommandPollInterval);
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('may still send'), findsOneWidget);
    expect(await _canSendTest(tester), isFalse);

    // Still asked, but less often.
    int polls = modems.polls;
    await tester.pump(kSmsCommandPollInterval);
    expect(modems.polls, polls);
    await tester.pump(kSmsCommandSlowPollInterval);
    expect(modems.polls, greaterThan(polls));

    // Not while the app is in the background, and again once it is back.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    polls = modems.polls;
    await tester.pump(kSmsCommandSlowPollInterval);
    expect(modems.polls, polls);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(kSmsCommandSlowPollInterval);
    expect(modems.polls, greaterThan(polls));

    modems.now = _now.add(kDeviceCommandExpiry + const Duration(seconds: 1));
    await tester.pump(kSmsCommandSlowPollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Test SMS · Expired'), findsOneWidget);
    expect(await _canSendTest(tester), isTrue);
    polls = modems.polls;
    await tester.pump(kSmsCommandSlowPollInterval);
    expect(modems.polls, polls);
  });

  testWidgets('coming back, a test SMS still waiting is picked up again', (
    WidgetTester tester,
  ) async {
    final _FakeModems fake = _FakeModems()
      ..commandStatus = DeviceCommandStatus.queued
      ..pendingGate = Completer<void>()
      ..pending = const DeviceCommand(
        id: 'c-1',
        kind: DeviceCommandKind.testSms,
        status: DeviceCommandStatus.queued,
      );
    await _pump(tester, fake: fake);
    PopupMenuButton<DeviceCommandKind> menu() =>
        tester.widget(_key('sms-actions-d-1'));
    expect(menu().enabled, isFalse, reason: 'not asked yet');

    fake.pendingGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Test SMS · Waiting for the device'), findsOneWidget);
    expect(await _canSendTest(tester), isFalse);

    fake.commandStatus = DeviceCommandStatus.done;
    await tester.pump(kSmsCommandPollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Test SMS · Done'), findsOneWidget);
    expect(await _canSendTest(tester), isTrue);
  });

  testWidgets('a lost reply follows the test SMS that did get queued', (
    WidgetTester tester,
  ) async {
    final _FakeModems modems = await _pump(tester);
    modems
      ..commandStatus = DeviceCommandStatus.queued
      ..loseReply = true;
    await tester.tap(_key('sms-actions-d-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send test SMS'));
    await tester.pumpAndSettle();
    await tester.enterText(_key('sms-test-to'), '9812345678');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Send test'));
    await tester.pumpAndSettle();

    expect(find.text('Test SMS · Waiting for the device'), findsOneWidget);
    expect(await _canSendTest(tester), isFalse);
  });

  testWidgets('no test SMS while it cannot be told one is waiting', (
    WidgetTester tester,
  ) async {
    final _FakeModems modems = await _pump(
      tester,
      fake: _FakeModems()..failPendingRead = true,
    );
    await tester.tap(_key('sms-actions-d-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send test SMS'));
    await tester.pumpAndSettle();
    await tester.enterText(_key('sms-test-to'), '9812345678');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Send test'));
    await tester.pumpAndSettle();

    expect(modems.queued, isEmpty);
    expect(find.textContaining('nothing was sent'), findsOneWidget);
  });

  testWidgets('a waiting test SMS leaves the other actions on', (
    WidgetTester tester,
  ) async {
    final _FakeModems fake = _FakeModems()
      ..testStatus = DeviceCommandStatus.queued
      ..pending = const DeviceCommand(
        id: 'c-test',
        kind: DeviceCommandKind.testSms,
        status: DeviceCommandStatus.queued,
      );
    await _pump(tester, fake: fake);

    await tester.tap(_key('sms-actions-d-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart SIM'));
    await tester.pumpAndSettle();
    expect(fake.queued, <DeviceCommandKind>[DeviceCommandKind.restartSim]);

    // The restart finishes, and the test SMS is followed again.
    await tester.pump(kSmsCommandPollInterval);
    await tester.pumpAndSettle();
    expect(find.text('Test SMS · Waiting for the device'), findsOneWidget);
    expect(await _canSendTest(tester), isFalse);

    fake.testStatus = DeviceCommandStatus.done;
    await tester.pump(kSmsCommandPollInterval);
    await tester.pumpAndSettle();
    expect(await _canSendTest(tester), isTrue);
  });

  testWidgets('signal bars only while online, a chevron where there is help', (
    WidgetTester tester,
  ) async {
    final Finder bars = find.byWidgetPredicate(
      (Widget w) =>
          w is Semantics && (w.properties.label ?? '').endsWith('of 4 bars'),
    );
    await _pump(tester);
    expect(bars, findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.textContaining('Last error'),
          matching: find.byType(Row),
        ),
        matching: find.byIcon(Icons.expand_more),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(
      tester,
      fake: _FakeModems()..seenAgo = const Duration(hours: 1),
    );
    expect(bars, findsNothing);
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
