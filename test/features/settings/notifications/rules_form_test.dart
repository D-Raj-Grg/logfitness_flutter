// The reminder schedule.
//
// Three things are worth a test here and the rest is layout: money survives the
// trip to the form and back as integer paisa, the welcome rule does not offer
// an hour it cannot honour, and a `time` column stays text.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides list
// stays an untyped literal (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/notification_rule.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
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
  Map<String, Object?>? lastUpdate;

  @override
  Future<List<NotificationRule>> listNotificationRules() async => rules;

  @override
  Future<void> updateNotificationRule(
    String ruleId, {
    required bool enabled,
    required int minAmountPaisa,
    required int repeatAfterDays,
    required String sendAtLocal,
  }) async {
    lastUpdate = <String, Object?>{
      'ruleId': ruleId,
      'enabled': enabled,
      'minAmountPaisa': minAmountPaisa,
      'repeatAfterDays': repeatAfterDays,
      'sendAtLocal': sendAtLocal,
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '${invocation.memberName} is not part of the rules form test',
  );
}

Future<void> _pump(WidgetTester tester, _FakeRepository repository) async {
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

  group('notificationRuleTitle', () {
    test('T-7 and T-1 read as sentences, not as offsets', () {
      expect(
        notificationRuleTitle(_rule(offsetDays: 7)),
        '7 days before a membership ends',
      );
      expect(
        notificationRuleTitle(_rule(offsetDays: 1)),
        'The day before a membership ends',
      );
    });

    test('the three acknowledgements read as moments, not offsets', () {
      // None of them waits, so none of the sentences may mention a number of
      // days: `offsetDays` is 0 on all three and carried only because it is
      // part of the rule's uniqueness key.
      expect(
        notificationRuleTitle(
          _rule(event: NotificationEvent.memberWelcome, offsetDays: 0),
        ),
        'When somebody buys their first membership',
      );
      expect(
        notificationRuleTitle(
          _rule(event: NotificationEvent.paymentReceived, offsetDays: 0),
        ),
        'Every time money is handed over',
      );
      expect(
        notificationRuleTitle(
          _rule(event: NotificationEvent.duesCleared, offsetDays: 0),
        ),
        'When a member has nothing left outstanding',
      );
    });

    test('dues read from zero days upward', () {
      expect(
        notificationRuleTitle(
          _rule(event: NotificationEvent.duesReminder, offsetDays: 0),
        ),
        'As soon as money is outstanding',
      );
      expect(
        notificationRuleTitle(
          _rule(event: NotificationEvent.duesReminder, offsetDays: 3),
        ),
        'When money has been outstanding for 3 days',
      );
    });
  });

  test('a rule for an event this build cannot name reads Other', () {
    expect(
      notificationRuleTitle(_rule(event: NotificationEvent.unknown)),
      'Other',
    );
  });

  testWidgets('a rule for an event this build cannot name sits under Other', (
    WidgetTester tester,
  ) async {
    // The console puts every rule it has no section for under "Other" with its
    // own switch (`rules-form.tsx`). Hiding it here would leave a rule the
    // console can switch on invisible on the phone.
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      _rule(id: 'rule-known'),
      _rule(id: 'rule-new', event: NotificationEvent.unknown, enabled: false),
    ]);
    await _pump(tester, repository);

    final Finder heading = find.byKey(
      const ValueKey<String>('rules-other-heading'),
    );
    expect(heading, findsOne);
    expect(
      find.byKey(const ValueKey<String>('rule-enabled-rule-new')),
      findsOne,
    );
    // The row's title is "Other" too -- this build has no name for the event
    // -- and so is the heading above it: two.
    expect(find.text('Other'), findsNWidgets(2));
    // Known reminders first, then the heading, then the unknown rule.
    final double known = tester
        .getTopLeft(
          find.byKey(const ValueKey<String>('rule-enabled-rule-known')),
        )
        .dy;
    final double other = tester
        .getTopLeft(find.byKey(const ValueKey<String>('rule-enabled-rule-new')))
        .dy;
    expect(tester.getTopLeft(heading).dy, greaterThan(known));
    expect(other, greaterThan(tester.getTopLeft(heading).dy));
    // No money floor or cadence is offered for a rule nobody can describe --
    // the console shows neither for an event outside dues and receipts.
    expect(
      find.byKey(const ValueKey<String>('rule-min-amount-rule-new')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('rule-repeat-rule-new')),
      findsNothing,
    );

    // The toggle works: switch it on and save, and the write carries that rule.
    await tester.tap(
      find.byKey(const ValueKey<String>('rule-enabled-rule-new')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('rule-save-rule-new')));
    await tester.pumpAndSettle();

    expect(repository.lastUpdate?['ruleId'], 'rule-new');
    expect(repository.lastUpdate?['enabled'], isTrue);
  });

  testWidgets('with nothing unlisted there is no Other heading', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _FakeRepository(<NotificationRule>[_rule(id: 'rule-known')]),
    );

    expect(
      find.byKey(const ValueKey<String>('rules-other-heading')),
      findsNothing,
    );
    expect(find.text('Other'), findsNothing);
  });

  testWidgets('the visitor welcome offers no hour', (
    WidgetTester tester,
  ) async {
    // It rides an `after insert` trigger on `visitors`, so a time picker here
    // would promise a schedule that does not exist.
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      _rule(
        id: 'rule-welcome',
        event: NotificationEvent.visitorWelcome,
        offsetDays: 0,
      ),
    ]);
    await _pump(tester, repository);

    expect(find.text('As soon as a visitor is logged at the desk'), findsOne);
    expect(find.text('Goes out within a minute'), findsOne);
    expect(
      find.byKey(const ValueKey<String>('rule-time-rule-welcome')),
      findsNothing,
    );
  });

  testWidgets('send_at_local round-trips 09:00:00 as 09:00', (
    WidgetTester tester,
  ) async {
    // A `time` column has no date and no zone. It stays text end to end;
    // parsing it into a `DateTime` invents both, and the org's timezone is not
    // the phone's.
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      _rule(sendAtLocal: '09:00:00'),
    ]);
    await _pump(tester, repository);

    expect(find.text('Send at 09:00'), findsOne);

    await tester.tap(find.byKey(const ValueKey<String>('rule-save-rule-1')));
    await tester.pumpAndSettle();

    expect(repository.lastUpdate?['sendAtLocal'], '09:00');
  });

  testWidgets('a dues threshold is edited in rupees and saved in paisa', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      _rule(
        id: 'rule-dues',
        event: NotificationEvent.duesReminder,
        offsetDays: 0,
        minAmountPaisa: 250000,
      ),
    ]);
    await _pump(tester, repository);

    expect(find.text('2500'), findsOne);

    await tester.enterText(
      find.byKey(const ValueKey<String>('rule-min-amount-rule-dues')),
      '3000',
    );
    await tester.tap(find.byKey(const ValueKey<String>('rule-save-rule-dues')));
    await tester.pumpAndSettle();

    expect(repository.lastUpdate?['minAmountPaisa'], 300000);
    expect(repository.lastUpdate?['minAmountPaisa'], isA<int>());
  });

  testWidgets('the receipt takes a floor but no cadence', (
    WidgetTester tester,
  ) async {
    // It fires every time money arrives, so "ask again after" is not a
    // question it has an answer to -- but an owner may still not want to spend
    // a message on small change.
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      _rule(
        id: 'rule-receipt',
        event: NotificationEvent.paymentReceived,
        offsetDays: 0,
        minAmountPaisa: 50000,
      ),
    ]);
    await _pump(tester, repository);

    expect(find.text('Every time money is handed over'), findsOne);
    expect(find.text('Goes out within a minute'), findsOne);
    expect(
      find.byKey(const ValueKey<String>('rule-time-rule-receipt')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('rule-min-amount-rule-receipt')),
      findsOne,
    );
    expect(
      find.byKey(const ValueKey<String>('rule-repeat-rule-receipt')),
      findsNothing,
    );
  });

  testWidgets('the renewal confirmation offers no hour either', (
    WidgetTester tester,
  ) async {
    // Same trigger-driven shape as the welcome: it goes out when the sale
    // does. The console shows "Goes out within a minute" and no time picker
    // for `membership_renewed`; this screen used to offer an hour.
    final _FakeRepository repository = _FakeRepository(<NotificationRule>[
      _rule(
        id: 'rule-renewed',
        event: NotificationEvent.membershipRenewed,
        offsetDays: 0,
      ),
    ]);
    await _pump(tester, repository);

    expect(find.text('Goes out within a minute'), findsOne);
    expect(
      find.byKey(const ValueKey<String>('rule-time-rule-renewed')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('rule-min-amount-rule-renewed')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('rule-repeat-rule-renewed')),
      findsNothing,
    );
  });

  testWidgets('the welcome and the clearance take neither', (
    WidgetTester tester,
  ) async {
    for (final (String id, NotificationEvent event)
        in <(String, NotificationEvent)>[
          ('rule-welcome', NotificationEvent.memberWelcome),
          ('rule-cleared', NotificationEvent.duesCleared),
        ]) {
      final _FakeRepository repository = _FakeRepository(<NotificationRule>[
        _rule(id: id, event: event, offsetDays: 0),
      ]);
      await _pump(tester, repository);

      expect(find.text('Goes out within a minute'), findsOne, reason: id);
      expect(
        find.byKey(ValueKey<String>('rule-min-amount-$id')),
        findsNothing,
        reason: id,
      );
      expect(
        find.byKey(ValueKey<String>('rule-repeat-$id')),
        findsNothing,
        reason: id,
      );
    }
  });
}
