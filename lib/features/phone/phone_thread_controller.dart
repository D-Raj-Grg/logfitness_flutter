// One conversation: every SMS to and from one number.
//
// Opening a thread is reading it, and reading it clears the unread dot. That is
// done here, off the thread's own state, so it holds for every way a thread can
// be opened (the list, a missed call's Message button, a message just sent) and
// not only for the one screen that happens to remember to call it. The console
// does the same from the open thread once it has painted (`MarkThreadRead`) and
// "re-runs when a new SMS lands in the open thread (the unread count goes up
// again)" -- so does this: it listens to its own state, which changes with every
// poll.
//
// A refresh is not `ref.invalidate`, for the reason written at the top of
// `phone_inbox_controller.dart`: a poll must not put a spinner over a thread
// somebody is reading.
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/phone/phone_inbox_controller.dart';
import 'package:logfitness_flutter/features/phone/phone_unread_controller.dart';

part 'phone_thread_controller.g.dart';

@riverpod
class PhoneThreadController extends _$PhoneThreadController {
  bool _marking = false;

  @override
  Future<PhoneThread> build(String msisdn) {
    listenSelf((
      AsyncValue<PhoneThread>? previous,
      AsyncValue<PhoneThread> next,
    ) {
      final PhoneThread? loaded = next.value;
      if (loaded != null && loaded.unreadCount > 0) _markRead(loaded);
    });
    return ref.watch(phoneRepositoryProvider).phoneThread(msisdn);
  }

  /// Re-reads the thread. Returns the failure, or null on success.
  Future<AppFailure?> refresh() async {
    try {
      final PhoneThread thread = await ref
          .read(phoneRepositoryProvider)
          .phoneThread(msisdn);
      if (!ref.mounted) return null;
      state = AsyncValue<PhoneThread>.data(thread);
      return null;
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      // A thread already on screen stays on screen. Only a thread that never
      // loaded becomes the error.
      if (ref.mounted && !state.hasValue) {
        state = AsyncValue<PhoneThread>.error(failure, stackTrace);
      }
      return failure;
    }
  }

  /// Marks what was unread when asked as read, here and on the server, and
  /// moves the badge and the list's dot.
  ///
  /// Allowed to fail quietly, as the console's `markThreadRead` is, and for the
  /// same stated reason: "A failed mark leaves the dot on; nothing the reader
  /// needs to act on." The thread has just been read through the same
  /// owner-and-manager rule, so a refusal here would already have been shown by
  /// that read. The next poll tries again.
  Future<void> _markRead(PhoneThread seen) async {
    if (_marking) return;
    _marking = true;
    final Set<String> asked = <String>{
      for (final PhoneInboundMessage message
          in seen.messages.whereType<PhoneInboundMessage>())
        if (!message.read) message.id,
    };
    try {
      await ref.read(phoneRepositoryProvider).phoneMarkRead(msisdn);
    } catch (_) {
      _marking = false;
      return;
    }
    _marking = false;
    if (!ref.mounted) return;

    // Only the messages that were asked about: one that arrived while the call
    // was in flight is still unread, and the next state change marks it.
    final PhoneThread? current = state.value;
    if (current != null) {
      state = AsyncValue<PhoneThread>.data(
        current.copyWith(
          messages: <PhoneMessage>[
            for (final PhoneMessage message in current.messages)
              message is PhoneInboundMessage && asked.contains(message.id)
                  ? message.copyWith(read: true)
                  : message,
          ],
        ),
      );
    }
    ref.invalidate(phoneUnreadProvider);
    if (ref.exists(phoneConversationsProvider)) {
      await ref.read(phoneConversationsProvider.notifier).refresh();
    }
  }
}
