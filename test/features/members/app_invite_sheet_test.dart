// The invite sheet, checked where a wrong tap costs a member their PIN.
//
// Every send makes a NEW PIN and the old one stops working, so what these pin
// down is when Send is allowed: never past a problem the database reported,
// never on a preview that is not for what is on screen, never for custom text
// that would lose its `{{pin}}`.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/app_invite.dart';
import 'package:logfitness_flutter/data/members/app_invite_repository.dart';
import 'package:logfitness_flutter/domain/validation/app_invite_pin.dart';
import 'package:logfitness_flutter/features/members/app_invite_sheet.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_invite_fakes.dart';

const Key _send = ValueKey<String>('app-invite-send');
const Key _body = ValueKey<String>('app-invite-preview-body');

/// Opens the sheet the way the app does, so closing it and the snackbar behind
/// it are real.
Future<void> _open(
  WidgetTester tester,
  FakeAppInviteRepository repository, {
  bool bulk = false,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [appInviteRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => Center(
              child: TextButton(
                key: const ValueKey<String>('open'),
                onPressed: () => bulk
                    ? showBulkAppInviteSheet(context)
                    : showAppInviteSheet(context, memberId: 'm-1'),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const ValueKey<String>('open')));
  await tester.pumpAndSettle();
}

FilledButton _sendButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(_send));

bool _sendEnabled(WidgetTester tester) => _sendButton(tester).onPressed != null;

String _text(WidgetTester tester, Key key) =>
    tester.widget<Text>(find.byKey(key)).data ?? '';

void main() {
  late FakeAppInviteRepository repository;

  setUp(() => repository = FakeAppInviteRepository());

  group('one member', () {
    testWidgets('says up front that sending makes a new PIN', (tester) async {
      await _open(tester, repository);

      expect(find.text('Invite to the app'), findsOneWidget);
      expect(
        find.text('Sending makes a new PIN. Their old PIN stops working.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the database\'s own preview, PIN masked', (
      tester,
    ) async {
      await _open(tester, repository);

      expect(_text(tester, _body), contains('••••••'));
      expect(find.text('To: 98413xxxxx'), findsOneWidget);
      expect(find.text('The member would read'), findsOneWidget);
      expect(repository.previews.single.memberId, 'm-1');
      expect(repository.previews.single.format, AppInviteFormat.page);
      expect(repository.previews.single.channel, AppInviteChannel.sms);
      expect(_sendEnabled(tester), isTrue);
      expect(find.text('Send invite by SMS'), findsOneWidget);
    });

    testWidgets('a preview problem blocks Send and says why', (tester) async {
      repository.previewFor = (_) =>
          previewOf(problem: 'The download link is not set up.');
      await _open(tester, repository);

      expect(find.text('The download link is not set up.'), findsOneWidget);
      expect(_sendEnabled(tester), isFalse);
    });

    testWidgets('a text too long once filled in is the same block', (
      tester,
    ) async {
      repository.previewFor = (_) => previewOf(
        problem:
            'The invite is too long once the links are filled in. '
            'Shorten the text.',
      );
      await _open(tester, repository);

      expect(_sendEnabled(tester), isFalse);
    });

    testWidgets('a refused preview shows the RPC sentence and blocks Send', (
      tester,
    ) async {
      // Another branch's member, for a branch-scoped manager.
      repository.previewError = appInviteFailure(
        const PostgrestException(message: 'Member not found', code: 'P0002'),
        kPreviewFallback,
      );
      await _open(tester, repository);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('app-invite-preview-error')),
          matching: find.text('Member not found'),
        ),
        findsOneWidget,
      );
      expect(_sendEnabled(tester), isFalse);
    });

    testWidgets('a member with no mobile starts on email', (tester) async {
      repository.previewFor = (AppInviteChannel channel) => previewOf(
        canSms: false,
        smsProblem: 'No mobile number on file.',
        subject: 'Your app login',
        to: channel == AppInviteChannel.email ? 'r***@x.com' : null,
      );
      await _open(tester, repository);

      expect(repository.previews.map((p) => p.channel), <AppInviteChannel>[
        AppInviteChannel.sms,
        AppInviteChannel.email,
      ]);
      expect(find.text('Send invite by email'), findsOneWidget);
      expect(find.text('Your app login'), findsOneWidget);
      // And SMS says why it is off, rather than just being grey.
      expect(find.text('SMS: No mobile number on file.'), findsOneWidget);
      expect(_sendEnabled(tester), isTrue);
    });

    testWidgets('a channel that cannot carry it blocks Send, in red', (
      tester,
    ) async {
      repository.previewFor = (_) => previewOf(
        canSms: false,
        canEmail: false,
        smsProblem: 'No mobile number on file.',
        emailProblem: 'No email on file.',
      );
      await _open(tester, repository);

      expect(
        find.byKey(const ValueKey<String>('app-invite-channel-problem')),
        findsOneWidget,
      );
      expect(find.text('No mobile number on file.'), findsWidgets);
      expect(_sendEnabled(tester), isFalse);
    });

    testWidgets('switching the link asks for a new preview', (tester) async {
      await _open(tester, repository);

      await tester.tap(
        find.byKey(const ValueKey<String>('app-invite-format-ios')),
      );
      await tester.pumpAndSettle();

      expect(repository.previews.last.format, AppInviteFormat.ios);
      expect(repository.previews.last.customBody, isNull);
    });

    testWidgets('Send queues the invite, closes, and reports where it went', (
      tester,
    ) async {
      await _open(tester, repository);

      await tester.tap(find.byKey(_send));
      await tester.pumpAndSettle();

      expect(repository.invites, hasLength(1));
      expect(repository.invites.single.memberId, 'm-1');
      expect(repository.invites.single.channel, AppInviteChannel.sms);
      expect(repository.invites.single.format, AppInviteFormat.page);
      expect(find.text('Invite to the app'), findsNothing);
      expect(find.text('Invite queued to 98413xxxxx'), findsOneWidget);
    });

    testWidgets('a slow send still closes the sheet when it lands', (
      tester,
    ) async {
      repository.gate = Completer<void>();
      await _open(tester, repository);

      await tester.tap(find.byKey(_send));
      await tester.pump();

      // Mid-send the barrier does not close it.
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Invite to the app'), findsOneWidget);

      repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(find.text('Invite to the app'), findsNothing);
      expect(find.text('Invite queued to 98413xxxxx'), findsOneWidget);
      expect(repository.invites, hasLength(1));
    });

    testWidgets('a refusal keeps the sheet open with the RPC\'s sentence', (
      tester,
    ) async {
      repository.inviteError = appInviteFailure(
        const PostgrestException(
          message:
              'This member\'s app account is also a staff login; a PIN cannot be set',
          code: '42501',
        ),
        kInviteFallback,
      );
      await _open(tester, repository);

      await tester.tap(find.byKey(_send));
      await tester.pumpAndSettle();

      expect(find.text('Invite to the app'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('app-invite-send-error')),
          matching: find.text(
            'This member\'s app account is also a staff login; a PIN cannot be set',
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Invite queued to 98413xxxxx'), findsNothing);
    });

    testWidgets('Cancel closes without sending', (tester) async {
      await _open(tester, repository);

      await tester.tap(find.byKey(const ValueKey<String>('app-invite-cancel')));
      await tester.pumpAndSettle();

      expect(find.text('Invite to the app'), findsNothing);
      expect(repository.invites, isEmpty);
    });

    testWidgets('shows the download link', (tester) async {
      await _open(tester, repository);

      expect(find.text('https://lordofgyms.com/app'), findsOneWidget);
    });
  });

  group('custom text', () {
    Future<void> openCustom(WidgetTester tester) async {
      await _open(tester, repository);
      await tester.tap(
        find.byKey(const ValueKey<String>('app-invite-format-custom')),
      );
      await tester.pumpAndSettle();
    }

    const Key field = ValueKey<String>('app-invite-custom-body');

    testWidgets('starts from the gym\'s own wording, placeholders intact', (
      tester,
    ) async {
      await openCustom(tester);

      final TextField box = tester.widget<TextField>(find.byKey(field));
      expect(
        box.controller!.text,
        'Hi {{first_name}}, PIN {{pin}}. Get it: {{app_link}}',
      );
      // Rendered with that text, as custom.
      expect(repository.previews.last.format, AppInviteFormat.custom);
      expect(
        repository.previews.last.customBody,
        'Hi {{first_name}}, PIN {{pin}}. Get it: {{app_link}}',
      );
      expect(_sendEnabled(tester), isTrue);
    });

    testWidgets('without {{pin}} the hint goes red and Send stays off', (
      tester,
    ) async {
      await openCustom(tester);

      await tester.enterText(find.byKey(field), 'Download the app now.');
      await tester.pump();

      final String hint = _text(
        tester,
        const ValueKey<String>('app-invite-pin-hint'),
      );
      expect(hint, contains(kAppInvitePinMessage));
      expect(hint, contains(kAppInvitePinHint));
      expect(_sendEnabled(tester), isFalse);

      // Even once the preview has caught up: the rule is the sheet's too.
      await tester.pump(kCustomPreviewDelay);
      await tester.pumpAndSettle();
      expect(_sendEnabled(tester), isFalse);
    });

    testWidgets('a {{pin}} glued to a word is refused the same way', (
      tester,
    ) async {
      await openCustom(tester);

      await tester.enterText(find.byKey(field), 'Your PIN{{pin}} is private.');
      await tester.pump(kCustomPreviewDelay);
      await tester.pumpAndSettle();

      expect(_sendEnabled(tester), isFalse);
    });

    testWidgets('Send waits for the preview of the text that is on screen', (
      tester,
    ) async {
      await openCustom(tester);

      await tester.enterText(find.byKey(field), 'Hi, your PIN is {{pin}}.');
      await tester.pump();
      // Typed, not yet rendered: what is previewed is the old text.
      expect(_sendEnabled(tester), isFalse);

      await tester.pump(kCustomPreviewDelay);
      await tester.pumpAndSettle();
      expect(repository.previews.last.customBody, 'Hi, your PIN is {{pin}}.');
      expect(_sendEnabled(tester), isTrue);
    });

    testWidgets('empty text asks for text, and renders nothing', (
      tester,
    ) async {
      await openCustom(tester);
      final int before = repository.previews.length;

      await tester.enterText(find.byKey(field), '');
      await tester.pump(kCustomPreviewDelay);
      await tester.pumpAndSettle();

      expect(find.text('Write the invite text.'), findsOneWidget);
      expect(_sendEnabled(tester), isFalse);
      expect(repository.previews.length, before);
    });

    testWidgets('a placeholder chip goes in with a space around it', (
      tester,
    ) async {
      await openCustom(tester);
      await tester.enterText(find.byKey(field), 'PIN');
      await tester.pump();

      await tester.tap(
        find.byKey(const ValueKey<String>('app-invite-var-pin')),
      );
      await tester.pump();

      final TextField box = tester.widget<TextField>(find.byKey(field));
      expect(box.controller!.text, 'PIN {{pin}}');
      await tester.pump(kCustomPreviewDelay);
      await tester.pumpAndSettle();
    });

    testWidgets('custom text is sent only with the custom format', (
      tester,
    ) async {
      await openCustom(tester);
      await tester.enterText(find.byKey(field), 'Your PIN is {{pin}}.');
      await tester.pump(kCustomPreviewDelay);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(_send));
      await tester.pumpAndSettle();

      expect(repository.invites.single.format, AppInviteFormat.custom);
      expect(repository.invites.single.customBody, 'Your PIN is {{pin}}.');
    });
  });

  group('everyone at once', () {
    testWidgets('shows who gets it and why the rest do not', (tester) async {
      await _open(tester, repository, bulk: true);

      expect(find.text('Invite members to the app'), findsOneWidget);
      expect(find.textContaining('12 members will get it.'), findsOneWidget);
      expect(find.textContaining('3 skipped (no mobile).'), findsOneWidget);
      expect(
        find.textContaining('2 invited in the last 7 days, skipped.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('40 already on the app, not included.'),
        findsOneWidget,
      );
      expect(find.text('Send to 12 by SMS'), findsOneWidget);
      expect(
        find.text('Each member gets a new PIN. Their old PIN stops working.'),
        findsOneWidget,
      );
    });

    testWidgets('previews with the sample member, and says it is a sample', (
      tester,
    ) async {
      await _open(tester, repository, bulk: true);

      expect(repository.previews.single.memberId, 'm-sample');
      expect(
        find.text('Each member reads (shown for one of them)'),
        findsOneWidget,
      );
      expect(_sendEnabled(tester), isTrue);
    });

    testWidgets('"all active" warns that the ones on the app get a new PIN', (
      tester,
    ) async {
      await _open(tester, repository, bulk: true);

      await tester.tap(
        find.byKey(const ValueKey<String>('app-invite-audience-all_active')),
      );
      await tester.pumpAndSettle();

      expect(repository.counts.last.$1, AppInviteAudience.allActive);
      expect(
        find.textContaining(
          'Includes 40 already on the app: their PIN changes.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('not included'), findsNothing);
    });

    testWidgets('the skip reason follows the channel', (tester) async {
      await _open(tester, repository, bulk: true);

      await tester.tap(
        find.byKey(const ValueKey<String>('app-invite-channel-email')),
      );
      await tester.pumpAndSettle();

      expect(repository.counts.last.$2, AppInviteChannel.email);
      expect(find.textContaining('3 skipped (no email).'), findsOneWidget);
      expect(find.text('Send to 12 by email'), findsOneWidget);
    });

    testWidgets('nobody to invite means nothing to send', (tester) async {
      repository.countFor = (_, _) => const AppInviteBulkCount(
        eligible: 0,
        noContact: 5,
        recentlyInvited: 0,
        onApp: 0,
      );
      await _open(tester, repository, bulk: true);

      expect(find.text('Nobody to invite.'), findsOneWidget);
      expect(find.textContaining('0 members will get it.'), findsOneWidget);
      expect(_sendEnabled(tester), isFalse);
      expect(repository.previews, isEmpty);
    });

    testWidgets('a refused head-count says so and blocks Send', (tester) async {
      repository.countError = appInviteFailure(
        const PostgrestException(
          message: 'Only owners and managers can invite members in bulk',
          code: '42501',
        ),
        kCountFallback,
      );
      await _open(tester, repository, bulk: true);

      expect(
        find.text('Only owners and managers can invite members in bulk'),
        findsOneWidget,
      );
      expect(_sendEnabled(tester), isFalse);
    });

    testWidgets('a preview problem blocks the bulk send as well', (
      tester,
    ) async {
      repository.previewFor = (_) =>
          previewOf(problem: 'The download link is not set up.');
      await _open(tester, repository, bulk: true);

      expect(_sendEnabled(tester), isFalse);
    });

    testWidgets('a slow bulk send closes the sheet too', (tester) async {
      repository.gate = Completer<void>();
      await _open(tester, repository, bulk: true);

      await tester.tap(find.byKey(_send));
      await tester.pump();
      repository.gate!.complete();
      await tester.pumpAndSettle();

      expect(find.byKey(_send), findsNothing);
      expect(find.textContaining('Invites queued for 12'), findsOneWidget);
      expect(repository.bulks, hasLength(1));
    });

    testWidgets('Send runs the bulk invite and summarises the result', (
      tester,
    ) async {
      repository.summary = const AppInviteBulkSummary(
        sent: 9,
        skipped: 2,
        failed: 1,
        firstError: 'The download link is not set up.',
      );
      await _open(tester, repository, bulk: true);

      await tester.tap(find.byKey(_send));
      await tester.pumpAndSettle();

      expect(repository.bulks.single.audience, AppInviteAudience.notOnApp);
      expect(repository.bulks.single.channel, AppInviteChannel.sms);
      expect(
        find.text(
          'Invites queued for 9 members, 2 skipped (no mobile), '
          '1 failed (The download link is not set up.)',
        ),
        findsOneWidget,
      );
      expect(find.text('Invite members to the app'), findsNothing);
    });
  });

  group('appInviteBulkCountText', () {
    const AppInviteBulkCount one = AppInviteBulkCount(
      eligible: 1,
      noContact: 0,
      recentlyInvited: 0,
      onApp: 0,
    );

    test('one member is singular and has no detail', () {
      final ({String headline, String detail}) text = appInviteBulkCountText(
        one,
        AppInviteAudience.notOnApp,
        AppInviteChannel.sms,
      );
      expect(text.headline, '1 member will get it.');
      expect(text.detail, isEmpty);
    });
  });
}
