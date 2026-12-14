// What the desk does on the Phone screen: write a message, reply in a thread,
// stop or restart offers to a number.
//
// Dart twin of the console's `app/(app)/phone/actions.ts`, minus the call
// forwarding and delivery-report actions, which stay on the console.
//
// Not auto-disposed, for the reason written at length on `SendMessage` in
// `send_message_controller.dart`: a write notifier nobody is watching is torn
// down after a frame, an RPC takes far longer than a frame, and the awaited
// call then resumes on a dead `Ref` -- the desk is told nothing about a write
// that happened. The state is one bool.
//
// Opt-out is the owner's, and the capability that offers the button
// (`managePhoneOptOuts`) is UX only; `phone_set_opt_out` raises 42501, "Only the
// owner can change who gets offers", and that sentence is the failure's
// message, shown as written: `phoneFailure` keeps it where `mapError` alone
// would flatten any 42501 to one generic line.
import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'package:logfitness_flutter/data/phone/phone_failure.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/validation/phone_send.dart';
import 'package:logfitness_flutter/features/phone/phone_inbox_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_thread_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';

part 'phone_actions_controller.g.dart';

/// What the sentences say when a write lands. Console copy, verbatim.
const String kPhoneQueuedNewMessage = 'Queued. It goes out within a minute.';
const String kPhoneQueuedReply = 'Queued.';

/// A send whose answer never arrived. The message may be queued all the same,
/// and an SMS cannot be recalled, so this never says "nothing was saved".
const String kPhoneMaybeSent =
    'No reply from the server, so the message may have been sent. Check the '
    'conversation before sending again.';
const String kPhoneOptOutAdded = 'Added. That number gets no more offers.';
const String kPhoneOptOutRemoved = 'Removed. Offers go to that number again.';

/// What an action came to. A screen either says what happened or says why not.
sealed class PhoneActionResult {
  const PhoneActionResult();
}

class PhoneActionSucceeded extends PhoneActionResult {
  const PhoneActionSucceeded(this.message, {this.to});

  final String message;

  /// The number a send went to once the database had normalised it, so the
  /// caller can open its thread. Null for an opt-out.
  final String? to;
}

/// Nothing was sent: the number or the message would not do, and these are the
/// console's sentences for it. No round trip was made.
class PhoneActionInvalid extends PhoneActionResult {
  const PhoneActionInvalid({this.toError, this.bodyError});

  final String? toError;
  final String? bodyError;

  /// The first sentence there is, for a place with room for one.
  String get message => toError ?? bodyError ?? 'Check the number and message.';
}

class PhoneActionFailed extends PhoneActionResult {
  const PhoneActionFailed(this.failure);

  final AppFailure failure;
}

@Riverpod(keepAlive: true)
class PhoneActions extends _$PhoneActions {
  @override
  bool build() => false; // true while a write is in flight

  /// A new message to a typed number or a picked member's number.
  Future<PhoneActionResult> sendNew({
    required String to,
    required String body,
  }) {
    final PhoneSendValidation checked = validatePhoneSend(to: to, body: body);
    if (!checked.isValid) return _invalid(checked);
    return _send(checked.to!, checked.body!, kPhoneQueuedNewMessage);
  }

  /// A reply in the open thread for [msisdn].
  Future<PhoneActionResult> reply({
    required String msisdn,
    required String body,
  }) {
    final PhoneSendValidation checked = validatePhoneReply(
      to: msisdn,
      body: body,
    );
    if (!checked.isValid) return _invalid(checked);
    return _send(checked.to!, checked.body!, kPhoneQueuedReply);
  }

  /// Nothing to send: the console's sentences for what was wrong, and no
  /// round trip.
  Future<PhoneActionResult> _invalid(PhoneSendValidation checked) {
    return Future<PhoneActionResult>.value(
      PhoneActionInvalid(
        toError: checked.toError,
        bodyError: checked.bodyError,
      ),
    );
  }

  /// Stops offers to a typed number.
  Future<PhoneActionResult> addOptOut(String number) {
    final ({String? number, String? error}) checked = validatePhoneNumber(
      number,
    );
    if (checked.error != null) {
      return Future<PhoneActionResult>.value(
        PhoneActionInvalid(toError: checked.error),
      );
    }
    return _run(() async {
      await ref
          .read(phoneRepositoryProvider)
          .phoneSetOptOut(checked.number!, out: true);
      await _refreshOptOuts();
      return const PhoneActionSucceeded(kPhoneOptOutAdded);
    });
  }

  /// Brings a number back in to offers.
  Future<PhoneActionResult> removeOptOut(String msisdn) {
    return _run(() async {
      await ref
          .read(phoneRepositoryProvider)
          .phoneSetOptOut(msisdn, out: false);
      await _refreshOptOuts();
      return const PhoneActionSucceeded(kPhoneOptOutRemoved);
    });
  }

  Future<PhoneActionResult> _send(String to, String body, String message) {
    return _run(() async {
      final PhoneSendResult sent;
      try {
        sent = await ref.read(phoneRepositoryProvider).phoneSend(to, body);
      } catch (error, stackTrace) {
        final AppFailure failure = phoneFailure(error, stackTrace);
        if (!_mayHaveSent(failure)) rethrow;
        _refreshSent(to);
        return PhoneActionFailed(
          AppFailure(
            FailureKind.unknown,
            kPhoneMaybeSent,
            cause: failure.cause,
            code: failure.code,
          ),
        );
      }
      _refreshSent(sent.to);
      return PhoneActionSucceeded(message, to: sent.to);
    });
  }

  /// Whether `phone_send` could have run despite [failure]. A database answer
  /// means it did not (the transaction rolled back); a lost connection, a
  /// gateway's 5xx or a reply that could not be read says nothing either way.
  bool _mayHaveSent(AppFailure failure) {
    if (failure.kind == FailureKind.offline) return true;
    if (failure.cause is PostgrestException) {
      // An HTTP status rather than a SQLSTATE: the answer came from in front
      // of the database.
      return RegExp(r'^5\d\d$').hasMatch(failure.code ?? '');
    }
    return failure.kind == FailureKind.unknown;
  }

  /// What the screens that are open are showing is now out of date: the list
  /// has a new last message, the thread a new bubble, and `phone_send` counts
  /// a reply as reading, so the badge may have moved.
  void _refreshSent(String to) {
    if (ref.exists(phoneConversationsProvider)) {
      unawaited(ref.read(phoneConversationsProvider.notifier).refresh());
    }
    if (ref.exists(phoneThreadControllerProvider(to))) {
      unawaited(ref.read(phoneThreadControllerProvider(to).notifier).refresh());
    }
    ref.invalidate(phoneUnreadProvider);
  }

  Future<void> _refreshOptOuts() async {
    if (ref.exists(phoneOptOutsProvider)) {
      await ref.read(phoneOptOutsProvider.notifier).refresh();
    }
  }

  Future<PhoneActionResult> _run(
    Future<PhoneActionResult> Function() action,
  ) async {
    // A double tap queues the message twice, and an SMS cannot be recalled.
    if (state) {
      return const PhoneActionFailed(
        AppFailure(FailureKind.invalid, 'That is already being sent.'),
      );
    }
    state = true;
    try {
      return await action();
    } catch (error, stackTrace) {
      // Never a silent catch. `phone_send` and `phone_set_opt_out` raise whole
      // sentences, and `phoneFailure` keeps them as written -- including a
      // 42501, which `mapError` alone would flatten to a generic line. The
      // repository has already mapped what it threw; this covers anything else
      // an action throws.
      return PhoneActionFailed(phoneFailure(error, stackTrace));
    } finally {
      state = false;
    }
  }
}
