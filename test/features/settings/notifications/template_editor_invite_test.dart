// The three app-invite wordings must keep `{{pin}}` (deferred from Task 0.1).
//
// An invite carries the member's new PIN, and the database scrubs those six
// digits out of every copy staff can read -- which only leaves nothing behind
// when no letter, digit or other placeholder touches the token
// (`app_invite_pin_ok`). So the editor says so, turns red while the rule is
// broken, and will not save such a wording; the save controller refuses it too.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides list
// stays an untyped literal (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/notification_template.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/validation/app_invite_pin.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_actions.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/settings/notifications/template_editor.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

class _FakeRepository implements NotificationsRepository {
  final List<({NotificationEvent event, String body, String? subject})> saved =
      <({NotificationEvent event, String body, String? subject})>[];

  @override
  Future<NotificationTemplatePreview?> previewNotificationTemplate(
    String orgId,
    NotificationEvent event,
    NotificationChannel channel,
    String locale,
  ) async => NotificationTemplatePreview(
    templateId: null,
    subject: null,
    // The standard invite wordings keep the PIN; the others have no rule.
    body: isAppInviteEvent(event)
        ? 'Hi {{first_name}}, PIN {{pin}}. Get it: {{app_link}}'
        : 'Hi {{member_name}}.',
  );

  @override
  Future<String> orgNotificationLocale(String orgId) async => 'en';

  @override
  Future<void> upsertNotificationTemplate({
    required String orgId,
    required NotificationEvent event,
    required NotificationChannel channel,
    required String locale,
    required String body,
    String? subject,
    String? updatedBy,
  }) async {
    saved.add((event: event, body: body, subject: subject));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '${invocation.memberName} is not part of the invite wording test',
  );
}

const AppClaims _claims = AppClaims(
  orgId: 'org-1',
  branchIds: <String>['branch-1'],
  staffRole: StaffRole.owner,
  staffId: 'staff-1',
);

Future<void> _pump(WidgetTester tester, _FakeRepository repository) async {
  // Eleven editors opened: tall enough that every Save button is on screen.
  tester.view.physicalSize = const Size(800, 12000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        notificationsRepositoryProvider.overrideWithValue(repository),
        claimsProvider.overrideWithValue(_claims),
      ],
      child: const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: TemplateEditor())),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await _openAll(tester);
}

/// The editors are collapsed rows now; open them all.
Future<void> _openAll(WidgetTester tester) async {
  for (final NotificationEvent event in kEditableTemplateEvents) {
    final Finder tile = find.byKey(
      ValueKey<String>('template-tile-${event.wire}'),
    );
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: tile, matching: find.byType(ListTile)).first,
    );
    await tester.pumpAndSettle();
  }
}

Key _body(NotificationEvent e) => ValueKey<String>('template-body-${e.wire}');
Key _hint(NotificationEvent e) =>
    ValueKey<String>('template-pin-hint-${e.wire}');
Key _save(NotificationEvent e) => ValueKey<String>('template-save-${e.wire}');

bool _saveEnabled(WidgetTester tester, NotificationEvent e) =>
    tester.widget<OutlinedButton>(find.byKey(_save(e))).onPressed != null;

Color? _hintColor(WidgetTester tester, NotificationEvent e) =>
    tester.widget<Text>(find.byKey(_hint(e))).style?.color;

void main() {
  late _FakeRepository repository;

  setUp(() => repository = _FakeRepository());

  testWidgets(
    'each invite wording shows the {{pin}} hint, calmly, while it holds',
    (tester) async {
      await _pump(tester, repository);

      for (final NotificationEvent event in kAppInviteEvents) {
        final String hint = tester.widget<Text>(find.byKey(_hint(event))).data!;
        expect(
          hint,
          startsWith('Keep {{pin}} in the text: the member needs it'),
        );
        expect(hint, contains(kAppInvitePinHint));
        expect(hint, contains('Invite to the app'));
        expect(_saveEnabled(tester, event), isTrue, reason: event.wire);
      }
    },
  );

  testWidgets('the other wordings have no such hint, and no such rule', (
    tester,
  ) async {
    await _pump(tester, repository);

    expect(find.byKey(_hint(NotificationEvent.renewalReminder)), findsNothing);
    // A renewal reminder with no {{pin}} is the normal case.
    await tester.enterText(
      find.byKey(_body(NotificationEvent.renewalReminder)),
      'See you soon.',
    );
    await tester.pump();
    expect(_saveEnabled(tester, NotificationEvent.renewalReminder), isTrue);
  });

  testWidgets('losing {{pin}} turns the hint red and takes Save away', (
    tester,
  ) async {
    await _pump(tester, repository);
    const NotificationEvent event = NotificationEvent.appInviteIos;
    final Color calm = _hintColor(tester, event)!;

    await tester.enterText(find.byKey(_body(event)), 'Download the app.');
    await tester.pump();

    final String hint = tester.widget<Text>(find.byKey(_hint(event))).data!;
    expect(hint, '$kAppInvitePinMessage $kAppInvitePinHint');
    expect(_hintColor(tester, event), isNot(calm));
    expect(_saveEnabled(tester, event), isFalse);
    // Only that wording: its siblings still hold.
    expect(_saveEnabled(tester, NotificationEvent.appInvite), isTrue);
    expect(_saveEnabled(tester, NotificationEvent.appInviteAndroid), isTrue);
  });

  testWidgets('a {{pin}} touching a word is refused, not just a missing one', (
    tester,
  ) async {
    await _pump(tester, repository);
    const NotificationEvent event = NotificationEvent.appInvite;

    await tester.enterText(find.byKey(_body(event)), 'Your PIN{{pin}} ok');
    await tester.pump();

    expect(_saveEnabled(tester, event), isFalse);

    await tester.enterText(find.byKey(_body(event)), 'Your PIN {{pin}} ok');
    await tester.pump();
    expect(_saveEnabled(tester, event), isTrue);
  });

  testWidgets('the {{pin}} chip drops the token in with a space around it', (
    tester,
  ) async {
    await _pump(tester, repository);
    const NotificationEvent event = NotificationEvent.appInviteAndroid;

    await tester.enterText(find.byKey(_body(event)), 'Your PIN');
    await tester.pump();
    expect(_saveEnabled(tester, event), isFalse);

    await tester.tap(
      find.byKey(ValueKey<String>('template-var-${event.wire}-pin')),
    );
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byKey(_body(event))).controller!.text,
      'Your PIN {{pin}}',
    );
    // Glued on, this would have been refused by the database.
    expect(_saveEnabled(tester, event), isTrue);
  });

  testWidgets('a wording that holds is saved', (tester) async {
    await _pump(tester, repository);
    const NotificationEvent event = NotificationEvent.appInvite;
    await tester.enterText(
      find.byKey(_body(event)),
      'Hi {{first_name}}, sign in with PIN {{pin}}.',
    );
    await tester.pump();

    await tester.tap(find.byKey(_save(event)));
    await tester.pumpAndSettle();

    expect(repository.saved.single.event, event);
    expect(
      repository.saved.single.body,
      'Hi {{first_name}}, sign in with PIN {{pin}}.',
    );
  });

  group('the save controller refuses it on its own', () {
    ProviderContainer container() {
      final ProviderContainer c = ProviderContainer(
        overrides: [
          notificationsRepositoryProvider.overrideWithValue(repository),
          claimsProvider.overrideWithValue(_claims),
        ],
      );
      addTearDown(c.dispose);
      c.listen(notificationSettingsActionsProvider, (_, _) {});
      return c;
    }

    Future<SettingsActionResult> save(
      ProviderContainer c,
      NotificationEvent event,
      String body, {
      String? subject,
    }) => c
        .read(notificationSettingsActionsProvider.notifier)
        .saveTemplate(
          event: event,
          channel: NotificationChannel.sms,
          locale: 'en',
          body: body,
          subject: subject,
        );

    test('an invite with no {{pin}} is not written', () async {
      final SettingsActionResult result = await save(
        container(),
        NotificationEvent.appInviteIos,
        'Download the app.',
      );

      expect(result, isA<SettingsActionFailed>());
      expect(
        (result as SettingsActionFailed).failure.message,
        kAppInvitePinMessage,
      );
      expect(repository.saved, isEmpty);
    });

    test('{{pin}} in the subject is not written either', () async {
      final SettingsActionResult result = await save(
        container(),
        NotificationEvent.appInvite,
        'Your PIN is {{pin}}.',
        subject: 'PIN {{pin}}',
      );

      expect(
        (result as SettingsActionFailed).failure.message,
        kAppInvitePinSubjectMessage,
      );
      expect(repository.saved, isEmpty);
    });

    test('a body that is checked after trimming', () async {
      final SettingsActionResult result = await save(
        container(),
        NotificationEvent.appInvite,
        '   Your PIN is {{pin}}.   ',
      );

      expect(result, isA<SettingsActionSucceeded>());
      expect(repository.saved.single.body, 'Your PIN is {{pin}}.');
    });

    test('another event needs no {{pin}}', () async {
      final SettingsActionResult result = await save(
        container(),
        NotificationEvent.duesReminder,
        'Please pay your dues.',
      );

      expect(result, isA<SettingsActionSucceeded>());
    });
  });
}
