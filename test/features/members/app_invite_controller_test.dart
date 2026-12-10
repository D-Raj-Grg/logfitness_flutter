// The invite send, and the sentences it reports.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/app_invite.dart';
import 'package:logfitness_flutter/data/members/app_invite_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/members/app_invite_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_invite_fakes.dart';

ProviderContainer _container(FakeAppInviteRepository repository) {
  final ProviderContainer container = ProviderContainer(
    overrides: [appInviteRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  // A notifier read with no listener is disposed between calls.
  container.listen(appInviteControllerProvider, (_, _) {});
  return container;
}

void main() {
  late FakeAppInviteRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeAppInviteRepository();
    container = _container(repository);
  });

  AppInviteController controller() =>
      container.read(appInviteControllerProvider.notifier);

  group('send', () {
    test('queues the invite and reports the masked destination', () async {
      final AppInviteOutcome outcome = await controller().send(
        memberId: 'm-1',
        channel: AppInviteChannel.sms,
        format: AppInviteFormat.page,
      );

      expect(outcome, isA<AppInviteSucceeded>());
      expect(
        (outcome as AppInviteSucceeded).message,
        'Invite queued to 98413xxxxx',
      );
      expect(repository.invites.single.memberId, 'm-1');
      expect(repository.invites.single.channel, AppInviteChannel.sms);
      expect(repository.invites.single.format, AppInviteFormat.page);
    });

    test('custom text goes with the custom format', () async {
      await controller().send(
        memberId: 'm-1',
        channel: AppInviteChannel.email,
        format: AppInviteFormat.custom,
        customBody: 'Hi {{first_name}}, PIN {{pin}}.',
      );

      expect(
        repository.invites.single.customBody,
        'Hi {{first_name}}, PIN {{pin}}.',
      );
      expect(repository.invites.single.channel, AppInviteChannel.email);
    });

    test(
      'a refusal reaches the caller as a refusal, in the RPC words',
      () async {
        // A branch-scoped manager inviting another branch's member: the database
        // refuses, and the desk reads the sentence it raised.
        repository.inviteError = appInviteFailure(
          const PostgrestException(
            message:
                'Only front desk, managers and owners can manage member PINs',
            code: '42501',
          ),
          kInviteFallback,
        );

        final AppInviteOutcome outcome = await controller().send(
          memberId: 'm-1',
          channel: AppInviteChannel.sms,
          format: AppInviteFormat.page,
        );

        expect(outcome, isA<AppInviteFailed>());
        final AppInviteFailed failed = outcome as AppInviteFailed;
        expect(failed.isRefusal, isTrue);
        expect(
          failed.failure.message,
          'Only front desk, managers and owners can manage member PINs',
        );
      },
    );

    test(
      'a failure that is not an AppFailure is still mapped to one',
      () async {
        repository.inviteError = StateError('boom');

        final AppInviteOutcome outcome = await controller().send(
          memberId: 'm-1',
          channel: AppInviteChannel.sms,
          format: AppInviteFormat.page,
        );

        expect(outcome, isA<AppInviteFailed>());
        expect((outcome as AppInviteFailed).failure.kind, FailureKind.unknown);
      },
    );

    test('is not busy afterwards, success or not', () async {
      repository.inviteError = StateError('boom');
      await controller().send(
        memberId: 'm-1',
        channel: AppInviteChannel.sms,
        format: AppInviteFormat.page,
      );
      expect(container.read(appInviteControllerProvider), isFalse);
    });

    test('a second send while one is in flight is refused, not queued', () async {
      // Every send makes a NEW PIN, so a double tap must not be a second invite.
      final Future<AppInviteOutcome> first = controller().send(
        memberId: 'm-1',
        channel: AppInviteChannel.sms,
        format: AppInviteFormat.page,
      );
      final AppInviteOutcome second = await controller().send(
        memberId: 'm-1',
        channel: AppInviteChannel.sms,
        format: AppInviteFormat.page,
      );
      await first;

      expect(second, isA<AppInviteFailed>());
      expect(repository.invites, hasLength(1));
    });
  });

  group('sendBulk', () {
    test('sends the audience, channel and format', () async {
      final AppInviteOutcome outcome = await controller().sendBulk(
        audience: AppInviteAudience.allActive,
        channel: AppInviteChannel.email,
        format: AppInviteFormat.ios,
      );

      expect(outcome, isA<AppInviteSucceeded>());
      expect(repository.bulks.single.audience, AppInviteAudience.allActive);
      expect(repository.bulks.single.channel, AppInviteChannel.email);
      expect(repository.bulks.single.format, AppInviteFormat.ios);
    });

    test('summarises sent, skipped and failed', () async {
      repository.summary = const AppInviteBulkSummary(
        sent: 9,
        skipped: 2,
        failed: 1,
        firstError: 'The download link is not set up.',
      );

      final AppInviteOutcome outcome = await controller().sendBulk(
        audience: AppInviteAudience.notOnApp,
        channel: AppInviteChannel.sms,
        format: AppInviteFormat.page,
      );

      expect(
        (outcome as AppInviteSucceeded).message,
        'Invites queued for 9 members, 2 skipped (no mobile), '
        '1 failed (The download link is not set up.)',
      );
    });

    test('a refusal on the whole run is a refusal', () async {
      repository.bulkError = appInviteFailure(
        const PostgrestException(
          message: 'Only owners and managers can invite members in bulk',
          code: '42501',
        ),
        kBulkFallback,
      );

      final AppInviteOutcome outcome = await controller().sendBulk(
        audience: AppInviteAudience.notOnApp,
        channel: AppInviteChannel.sms,
        format: AppInviteFormat.page,
      );

      expect((outcome as AppInviteFailed).isRefusal, isTrue);
      expect(
        outcome.failure.message,
        'Only owners and managers can invite members in bulk',
      );
    });
  });

  group('appInviteBulkMessage', () {
    const AppInviteBulkSummary clean = AppInviteBulkSummary(
      sent: 1,
      skipped: 0,
      failed: 0,
    );

    test('one member is singular and says nothing about zero skips', () {
      expect(
        appInviteBulkMessage(clean, AppInviteChannel.sms),
        'Invites queued for 1 member',
      );
    });

    test('the skip reason follows the channel', () {
      const AppInviteBulkSummary skipped = AppInviteBulkSummary(
        sent: 5,
        skipped: 4,
        failed: 0,
      );
      expect(
        appInviteBulkMessage(skipped, AppInviteChannel.sms),
        'Invites queued for 5 members, 4 skipped (no mobile)',
      );
      expect(
        appInviteBulkMessage(skipped, AppInviteChannel.email),
        'Invites queued for 5 members, 4 skipped (no email)',
      );
    });

    test('a failure with no sentence is just counted', () {
      const AppInviteBulkSummary failed = AppInviteBulkSummary(
        sent: 5,
        skipped: 0,
        failed: 2,
      );
      expect(
        appInviteBulkMessage(failed, AppInviteChannel.sms),
        'Invites queued for 5 members, 2 failed',
      );
    });
  });

  group('a refused read is not retried', () {
    // Riverpod 3 retries a failed provider after 200 ms, then 400 ms, ... The
    // database's refusal of this text, member or role will not change, so the
    // sentence should show once and stay.
    test('the preview asks the database once', () async {
      repository.previewError = appInviteFailure(
        PostgrestException(message: 'Put {{pin}} in the text.', code: '23514'),
        kPreviewFallback,
      );
      final ProviderContainer reader = _container(repository);
      const AppInvitePreviewRequest request = (
        memberId: 'm-1',
        format: AppInviteFormat.custom,
        channel: AppInviteChannel.sms,
        customBody: 'Hello',
      );
      final ProviderSubscription<AsyncValue<AppInvitePreview>> hold = reader
          .listen(appInvitePreviewProvider(request), (_, _) {});
      addTearDown(hold.close);

      await Future<void>.delayed(const Duration(milliseconds: 700));

      expect(repository.previews, hasLength(1));
      expect(hold.read().hasError, isTrue);
    });

    test('the bulk head-count asks the database once', () async {
      repository.countError = appInviteFailure(
        PostgrestException(message: 'Not allowed.', code: '42501'),
        kCountFallback,
      );
      final ProviderContainer reader = _container(repository);
      const AppInviteBulkKey key = (
        audience: AppInviteAudience.notOnApp,
        channel: AppInviteChannel.sms,
      );
      final ProviderSubscription<AsyncValue<AppInviteBulkCount>> hold = reader
          .listen(appInviteBulkCountProvider(key), (_, _) {});
      addTearDown(hold.close);

      await Future<void>.delayed(const Duration(milliseconds: 700));

      expect(repository.counts, hasLength(1));
      expect(hold.read().hasError, isTrue);
    });
  });

  test('MemberIdSet compares by contents, whatever the order', () {
    expect(
      MemberIdSet(<String>['b', 'a']),
      MemberIdSet(<String>['a', 'b', 'a']),
    );
    expect(
      MemberIdSet(<String>['a']).hashCode,
      MemberIdSet(<String>['a']).hashCode,
    );
    expect(MemberIdSet(<String>['a']) == MemberIdSet(<String>['b']), isFalse);
  });
}
