// "Send now" in Settings -> Notifications (owner only).
//
// Dart twin of `loadSendNowPreview`, `runSendNow` and `sendNowTest` in
// `logfitness_saas/app/(app)/settings/notifications/actions.ts`. The sentences
// are the console's, returned from here rather than composed in the widget, so
// the two clients say the same thing about the same outcome.
//
// Two facts this controller exists to keep true.
//
// **Only the four messages the database answers are ever asked about.** Any
// other event is "Unknown message." before a round trip, as `sendNowEventSchema`
// upstream.
//
// **A refusal reads as the database's sentence.** `send_now_preview` and
// `send_notification_now` raise "Only an owner can send this by hand" with
// `42501`; the generic "outside the branches or the role you are assigned to"
// would say something untrue about a screen that has no branches in it.
//
// Widgets call controllers; controllers call repositories (PLANNING.md §6).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/announcements/announcements_repository.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/send_now.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';

/// What the sheet's count box is told: the preview, or why there is none.
sealed class SendNowPreviewResult {
  const SendNowPreviewResult();
}

class SendNowPreviewLoaded extends SendNowPreviewResult {
  const SendNowPreviewLoaded(this.preview);

  final SendNowPreview preview;
}

class SendNowPreviewFailed extends SendNowPreviewResult {
  const SendNowPreviewFailed(this.failure);

  final AppFailure failure;
}

/// The result of one write. A screen either says what went out or says why
/// nothing did; there is no third case.
sealed class SendNowActionResult {
  const SendNowActionResult();
}

class SendNowQueued extends SendNowActionResult {
  const SendNowQueued(this.result);

  final SendNowResult result;

  String get message =>
      '${result.queued} queued. They go out over the next few minutes.'
      '${result.noNumber > 0 ? ' ${result.noNumber} had no usable number.' : ''}';
}

class SendNowTestQueued extends SendNowActionResult {
  const SendNowTestQueued();

  String get message => 'Test queued. It goes out within a minute.';
}

class SendNowActionFailed extends SendNowActionResult {
  const SendNowActionFailed(this.failure);

  final AppFailure failure;

  /// The database refused. Role gating in this app is UX only (CLAUDE.md), so a
  /// refusal means a button was offered that the caller was never allowed to
  /// press.
  bool get isRefusal => failure.isRefusal;
}

const AppFailure _unknownMessage = AppFailure(
  FailureKind.invalid,
  'Unknown message.',
);

/// The console's `rpcErrorMessage` for `send_now_preview` and
/// `send_notification_now`: the database's own sentence, and for their
/// owner-only refusal the sentence they raise.
AppFailure sendNowFailure(Object error, [StackTrace? stackTrace]) {
  final AppFailure failure = mapError(error, stackTrace);
  if (failure.isRefusal) {
    return AppFailure(
      FailureKind.refused,
      'Only an owner can send this by hand.',
      cause: failure.cause,
      code: failure.code,
    );
  }
  return failure;
}

/// `true` while a write is in flight. One at a time: a double tap on a send to
/// every member is not a second intent (and inside the same minute the database
/// dedupes it anyway, but the second press should never leave the phone).
///
/// Not auto-disposed (a hand-written `NotifierProvider` is not), for the reason
/// `send_message_controller.dart` writes out: an RPC outlives a frame, and a
/// write notifier nobody watches would resume on a dead `Ref`.
class SendNowController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Who [event] would reach and what it would say. Read-only, so it is not
  /// held to the one-at-a-time rule.
  Future<SendNowPreviewResult> loadPreview(NotificationEvent event) async {
    if (!kSendNowEvents.contains(event)) {
      return const SendNowPreviewFailed(_unknownMessage);
    }
    try {
      return SendNowPreviewLoaded(
        await ref.read(notificationsRepositoryProvider).previewSendNow(event),
      );
    } catch (error, stackTrace) {
      return SendNowPreviewFailed(sendNowFailure(error, stackTrace));
    }
  }

  /// Queue [event] for everyone it applies to today.
  Future<SendNowActionResult> send(
    NotificationEvent event, {
    required bool includeRecent,
  }) {
    return _run(() async {
      if (!kSendNowEvents.contains(event)) throw _unknownMessage;
      return SendNowQueued(
        await ref
            .read(notificationsRepositoryProvider)
            .sendNotificationNow(event, includeRecent: includeRecent),
      );
    });
  }

  /// The sample, word for word, to one number. The sample is already rendered,
  /// so the announcement test sends it as is (`sendAnnouncementTest` upstream).
  Future<SendNowActionResult> sendTest({
    required String body,
    required String to,
  }) {
    return _run(() async {
      final String text = body.trim();
      final String number = to.trim();
      if (text.isEmpty) {
        throw const AppFailure(FailureKind.invalid, 'Nothing to send yet.');
      }
      if (number.length < 3) {
        throw const AppFailure(FailureKind.invalid, 'Which number?');
      }
      try {
        await ref
            .read(announcementsRepositoryProvider)
            .sendAnnouncementTest(body: text, to: number);
      } catch (error, stackTrace) {
        // Not `sendNowFailure`: a test goes through `send_announcement_test`,
        // which is gated by `jwt_can_announce()`, not by "owner only", so the
        // owner-only sentence would be wrong if that gate ever widens.
        return SendNowActionFailed(mapError(error, stackTrace));
      }
      return const SendNowTestQueued();
    });
  }

  Future<SendNowActionResult> _run(
    Future<SendNowActionResult> Function() action,
  ) async {
    if (state) {
      return const SendNowActionFailed(
        AppFailure(FailureKind.invalid, 'That is already being sent.'),
      );
    }

    state = true;
    try {
      return await action();
    } catch (error, stackTrace) {
      // Never a silent catch: the RPCs raise whole sentences and `mapError`
      // passes them through verbatim.
      return SendNowActionFailed(sendNowFailure(error, stackTrace));
    } finally {
      state = false;
    }
  }
}

final NotifierProvider<SendNowController, bool> sendNowControllerProvider =
    NotifierProvider<SendNowController, bool>(SendNowController.new);
