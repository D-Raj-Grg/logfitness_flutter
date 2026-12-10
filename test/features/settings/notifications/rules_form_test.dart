// The reminder schedule.
//
// Money survives the trip to the form and back as integer paisa, an immediate
// rule offers no hour it cannot honour, and each change saves only itself and
// goes back when the write fails.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides list
// stays an untyped literal (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/notification_rule.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/settings/notifications/rules_form.dart';

NotificationRule _rule({
  String id = 'rule-1',
  NotificationEvent event = NotificationEvent.renewalReminder,
  int offsetDays = 7,
  bool enabled = true,
  int minAmountPaisa = 0,
  int repeatAfterDays = 7,
  String sendAtLocal = '09:00:00',
}) => NotificationRule(
  id: id,
  orgId: 'org-1',
  event: event,
  channel: NotificationChannel.sms,
  enabled: enabled,
  offsetDays: offsetDays,
  minAmountPaisa: minAmountPaisa,
  repeatAfterDays: repeatAfterDays,
  sendAtLocal: sendAtLocal,
  createdAt: DateTime.utc(2026, 9, 1),
  updatedAt: DateTime.utc(2026, 9, 1),
);

class _FakeRepository implements NotificationsRepository {
  _FakeRepository(this.rules);

  List<NotificationRule> rules;
  final List<Map<String, Object?>> updates = <Map<String, Object?>>[];
  AppFailure? refuse;

  @override
  Future<List<NotificationRule>> listNotificationRules() async => rules;

  @override
  Future<void> updateNotificationRule(
    String ruleId, {
    bool? enabled,
    int? minAmountPaisa,
    int? repeatAfterDays,
    String? sendAtLocal,
  }) async {
    if (refuse != null) throw refuse!;
    updates.add(<String, Object?>{
      'ruleId': ruleId,
      'enabled': ?enabled,
      'minAmountPaisa': ?minAmountPaisa,
      'repeatAfterDays': ?repeatAfterDays,
      'sendAtLocal': ?sendAtLocal,
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '${invocation.memberName} is not part of the rules form test',
  );
}

Future<void> _pump(WidgetTester tester, _FakeRepository repository) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        notificationsRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: RulesForm())),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _key(String key) => find.byKey(ValueKey<String>(key));

/// Tap the rule's name, which opens its fields.
Future<void> _expand(WidgetTester tester, NotificationRule rule) async {
  await tester.tap(find.text(notificationRuleTitle(rule)).last);
  await tester.pumpAndSettle();
}

Switch _switch(WidgetTester tester, String id) =>
    tester.widget<Switch>(_key('rule-enabled-$id'));

void main() {
  group('rupees and paisa', () {
    test('round-trips as integers', () {
      // Money is integer paisa below the render boundary (CLAUDE.md). A double
      // anywhere in here is a threshold that drifts by a paisa and a member
      // chased over a rounding error.
      for (final int paisa in <int>[0, 100, 250000, 199, 10000000]) {
        expect(rupeesFieldToPaisa(paisaToRupeesField(paisa)), paisa);
      }
    });

    test('reads whole rupees, and paisa when they are typed', () {
      expect(rupeesFieldToPaisa('2500'), 250000);
      expect(rupeesFieldToPaisa('2,500'), 250000);
      expect(rupeesFieldToPaisa('1.5'), 150);
      expect(rupeesFieldToPaisa('1.55'), 155);
      // A third decimal place is not money here, and rounding it would invent
      // a paisa the owner did not type.
      expect(rupeesFieldToPaisa('1.559'), 155);
      expect(rupeesFieldToPaisa(''), 0);
    });

    test('refuses what is not an amount', () {
      expect(rupeesFieldToPaisa('abc'), isNull);
      expect(rupeesFieldToPaisa('1.2.3'), isNull);
      expect(rupeesFieldToPaisa('-5'), isNull);
    });
  });

  test('the names carry the timing, as on the console', () {
    expect(
      notificationRuleTitle(_rule(offsetDays: 7)),
      'Renewal reminder (7 days before)',
    );
    expect(
      notificationRuleTitle(_rule(offsetDays: 1)),
      'Renewal reminder (1 day before)',
    );
    expect(
      notificationRuleTitle(
        _rule(event: NotificationEvent.duesReminder, offsetDays: 0),
      ),
      'Dues reminder',
    );
    expect(
      notificationRuleTitle(
        _rule(event: NotificationEvent.duesReminder, offsetDays: 3),
      ),
      'Dues reminder (3 days overdue)',
    );
    expect(
      notificationRuleTitle(
        _rule(event: NotificationEvent.visitorFollowUp, offsetDays: 3),
      ),
      'Visitor follow-up (3 days after)',
    );
    expect(
      notificationRuleTitle(_rule(event: NotificationEvent.unknown)),
      'Other',
    );
  });

  testWidgets('a closed rule is its name, a switch and a summary', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeRepository(<NotificationRule>[
        _rule(
          id: 'dues',
          event: NotificationEvent.duesReminder,
          offsetDays: 0,
          sendAtLocal: '10:00:00',
        ),
      ]),
    );

    expect(find.text('Payments'), findsOne);
    expect(find.text('10:00 · every 7 days'), findsOne);
    expect(_key('rule-enabled-dues'), findsOne);
    expect(_key('rule-time-dues'), findsNothing);
    expect(_key('rule-min-amount-dues'), findsNothing);
  });

  testWidgets('a rule for an unknown event sits under Other', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      _rule(id: 'known'),
      _rule(id: 'new', event: NotificationEvent.unknown, enabled: false),
    ]);
    await _pump(tester, repository);

    final Finder heading = _key('rules-other-heading');
    expect(heading, findsOne);
    expect(
      tester.getTopLeft(heading).dy,
      greaterThan(tester.getTopLeft(_key('rule-enabled-known')).dy),
    );
    expect(
      tester.getTopLeft(_key('rule-enabled-new')).dy,
      greaterThan(tester.getTopLeft(heading).dy),
    );

    await tester.tap(_key('rule-enabled-new'));
    await tester.pumpAndSettle();
    expect(repository.updates.single, <String, Object?>{
      'ruleId': 'new',
      'enabled': true,
    });
    expect(find.text('Other: Turned on.'), findsOne);
  });

  testWidgets('a refused switch goes back and says why', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      _rule(id: 'r'),
    ])..refuse = const AppFailure(FailureKind.refused, 'Only an owner can.');
    await _pump(tester, repository);

    await tester.tap(_key('rule-enabled-r'));
    await tester.pumpAndSettle();

    expect(_switch(tester, 'r').value, isTrue);
    expect(
      find.text('Renewal reminder (7 days before): Only an owner can.'),
      findsOne,
    );
  });

  testWidgets('an immediate rule offers no hour', (WidgetTester tester) async {
    for (final NotificationEvent event in <NotificationEvent>[
      NotificationEvent.visitorWelcome,
      NotificationEvent.memberWelcome,
      NotificationEvent.duesCleared,
      NotificationEvent.membershipRenewed,
    ]) {
      final NotificationRule rule = _rule(id: 'r', event: event, offsetDays: 0);
      await _pump(tester, _FakeRepository(<NotificationRule>[rule]));
      expect(find.text('Within a minute'), findsOne, reason: event.wire);
      await _expand(tester, rule);

      expect(
        find.textContaining(' Goes out within a minute.'),
        findsOne,
        reason: event.wire,
      );
      expect(_key('rule-time-r'), findsNothing, reason: event.wire);
      expect(_key('rule-min-amount-r'), findsNothing, reason: event.wire);
      expect(_key('rule-repeat-r'), findsNothing, reason: event.wire);
    }
  });

  testWidgets('a picked time saves alone, as HH:MM', (
    WidgetTester tester,
  ) async {
    final NotificationRule rule = _rule(id: 'r', sendAtLocal: '09:00:00');
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      rule,
    ]);
    await _pump(tester, repository);
    await _expand(tester, rule);

    // OK on the same time writes nothing.
    await tester.tap(_key('rule-time-r'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(repository.updates, isEmpty);

    await tester.tap(_key('rule-time-r'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PM'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(repository.updates.single, <String, Object?>{
      'ruleId': 'r',
      'sendAtLocal': '21:00',
    });
    expect(find.text('Send at 21:00'), findsOne);
  });

  testWidgets('an amount is typed in rupees and saved alone, in paisa', (
    WidgetTester tester,
  ) async {
    final NotificationRule rule = _rule(
      id: 'r',
      event: NotificationEvent.paymentReceived,
      offsetDays: 0,
      minAmountPaisa: 250000,
    );
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      rule,
    ]);
    await _pump(tester, repository);
    await _expand(tester, rule);
    expect(find.text('If over (Rs)'), findsOne);
    expect(_key('rule-repeat-r'), findsNothing);

    // The console's ceiling, Rs 10,000,000, is accepted.
    await tester.enterText(_key('rule-min-amount-r'), '10000000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(repository.updates.single, <String, Object?>{
      'ruleId': 'r',
      'minAmountPaisa': 1000000000,
    });
  });

  testWidgets('a number that cannot be saved goes back', (
    WidgetTester tester,
  ) async {
    final NotificationRule rule = _rule(
      id: 'r',
      event: NotificationEvent.duesReminder,
      offsetDays: 0,
      minAmountPaisa: 250000,
    );
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      rule,
    ]);
    await _pump(tester, repository);
    await _expand(tester, rule);

    Future<void> type(String key, String text) async {
      await tester.enterText(_key(key), text);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    String shown(String key) =>
        tester.widget<TextField>(_key(key)).controller!.text;

    await type('rule-min-amount-r', '10000001');
    expect(shown('rule-min-amount-r'), '2500');
    expect(find.text('Dues reminder: That is too large'), findsOne);

    // Blank is not "no minimum".
    await type('rule-min-amount-r', '');
    expect(shown('rule-min-amount-r'), '2500');

    await type('rule-repeat-r', '400');
    expect(shown('rule-repeat-r'), '7');
    expect(repository.updates, isEmpty);

    repository.refuse = const AppFailure(FailureKind.offline, 'No connection.');
    await type('rule-repeat-r', '3');
    expect(shown('rule-repeat-r'), '7');
  });
}
