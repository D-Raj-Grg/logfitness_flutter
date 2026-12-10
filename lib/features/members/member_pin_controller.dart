// A member's LOG Fitness app PIN, from the desk: the state behind
// `member_pin_sheet.dart`. The console's `member-pin-controls.tsx` and
// `app/(app)/members/[id]/pin-actions.ts`.
//
// WHERE A GENERATED PIN LIVES
//
// In exactly one place: [MemberPinSheetState.pin], in an auto-disposing
// provider that only the open sheet watches. Closing the sheet disposes the
// provider and the PIN with it; the app going to the background drops it
// first ([MemberPinSheet.forgetPin]). It is never put in a route, a snackbar,
// a log line or anything another screen reads, and [MemberPinSheetState]'s
// `toString` says whether there is a PIN, never what it is. Global
// constraints: "PINs never logged, never put in URLs, never kept in state
// after the sheet closes; generated PIN shown once."
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/members/member_pin.dart';
import 'package:logfitness_flutter/data/members/member_pin_repository.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_requests_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/common/rpc_failure.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';

/// The member app's helper line, verbatim from the console.
const String kMemberPinHelper =
    'Member signs in to the LOG Fitness app with card number or phone + this '
    'PIN.';

/// Why "Send new PIN by SMS" is off, verbatim from the console.
const String kMemberPinNoPhoneHint =
    'No phone on the member’s record, so a PIN cannot be texted.';

/// A custom PIN: exactly 6 digits, nothing else. The RPC enforces the same
/// rule ("A PIN is exactly 6 digits").
final RegExp kCustomPinPattern = RegExp(r'^[0-9]{6}$');

/// "Locked until …" / "PIN set (date)" / "No PIN" -- the console's
/// `pinStatusLabel`.
String pinStatusLabel(MemberPinStatus? status) {
  if (status == null) return 'Status unavailable';
  final DateTime? lockedUntil = status.lockedUntil;
  if (lockedUntil != null) return 'Locked until ${formatDateTime(lockedUntil)}';
  if (status.hasPin) {
    final DateTime? setAt = status.setAt;
    return setAt != null ? 'PIN set ${formatDate(setAt)}' : 'PIN set';
  }
  return 'No PIN';
}

Duration? _noRetry(int retryCount, Object error) => null;

/// Whether the member has a PIN, is locked out, and since when. Never the
/// PIN.
final memberPinStatusProvider = FutureProvider.autoDispose
    .family<MemberPinStatus, String>((ref, String memberId) {
      return ref
          .watch(memberPinRepositoryProvider)
          .getMemberPinStatus(memberId);
    }, retry: _noRetry);

/// Which part of the PIN flow the sheet is showing.
enum MemberPinView { menu, custom, remove, reveal, sms }

@immutable
class MemberPinSheetState {
  const MemberPinSheetState({
    this.view = MemberPinView.menu,
    this.pin,
    this.error,
    this.busy = false,
  });

  final MemberPinView view;

  /// A PIN the database just generated, while it is on screen. Null
  /// otherwise -- always null once the sheet is closed.
  final String? pin;

  /// The database's own sentence for the last refusal, shown in the sheet.
  final String? error;
  final bool busy;

  MemberPinSheetState copyWith({
    MemberPinView? view,
    String? Function()? pin,
    String? Function()? error,
    bool? busy,
  }) => MemberPinSheetState(
    view: view ?? this.view,
    pin: pin != null ? pin() : this.pin,
    error: error != null ? error() : this.error,
    busy: busy ?? this.busy,
  );

  /// Redacted on purpose: whatever prints this -- a debugger, a provider
  /// observer, an error report -- learns that a PIN is showing, not the PIN.
  @override
  String toString() =>
      'MemberPinSheetState(view: ${view.name}, busy: $busy, '
      'pin: ${pin == null ? 'none' : 'hidden'})';
}

/// What a finished PIN action wants said after the sheet closes.
sealed class MemberPinOutcome {
  const MemberPinOutcome();
}

/// Done; close the sheet and say [message].
class MemberPinClosed extends MemberPinOutcome {
  const MemberPinClosed(this.message);
  final String message;
}

/// The new PIN is on screen; keep the sheet open.
class MemberPinRevealed extends MemberPinOutcome {
  const MemberPinRevealed();
}

/// Refused or failed; the sentence is in [MemberPinSheetState.error].
class MemberPinFailed extends MemberPinOutcome {
  const MemberPinFailed(this.failure);
  final AppFailure failure;
}

class MemberPinSheet extends Notifier<MemberPinSheetState> {
  MemberPinSheet(this.memberId);

  final String memberId;

  @override
  MemberPinSheetState build() => const MemberPinSheetState();

  void show(MemberPinView view) {
    // Leaving the reveal for anything else forgets the PIN.
    state = MemberPinSheetState(view: view);
  }

  /// Drops a generated PIN from state. Called when the app goes to the
  /// background; a PIN shown once is not shown again on return.
  void forgetPin() {
    if (state.pin == null && state.view != MemberPinView.reveal) return;
    state = const MemberPinSheetState();
  }

  /// "Generate new PIN": the database makes six digits and they come back
  /// once.
  Future<MemberPinOutcome> generate() {
    return _run(() async {
      final String? pin = await ref
          .read(memberPinRepositoryProvider)
          .setMemberPin(memberId: memberId);
      if (!ref.mounted) return const MemberPinClosed('');
      _refreshStatus();
      // The old PIN is already replaced; a reveal with nothing in it would
      // tell the desk to read out a PIN that is not there.
      if (pin == null || pin.isEmpty) {
        throw const AppFailure(
          FailureKind.unknown,
          'The PIN could not be set.',
        );
      }
      state = MemberPinSheetState(view: MemberPinView.reveal, pin: pin);
      return const MemberPinRevealed();
    });
  }

  /// "Set PIN": a desk-typed custom PIN, exactly 6 digits.
  Future<MemberPinOutcome> setCustom(String pin) {
    if (!kCustomPinPattern.hasMatch(pin)) {
      const AppFailure failure = AppFailure(
        FailureKind.invalid,
        'Exactly 6 digits',
      );
      state = state.copyWith(error: () => failure.message);
      return Future<MemberPinOutcome>.value(const MemberPinFailed(failure));
    }
    return _run(() async {
      await ref
          .read(memberPinRepositoryProvider)
          .setMemberPin(memberId: memberId, pin: pin);
      _refreshStatus();
      return const MemberPinClosed('PIN set.');
    });
  }

  Future<MemberPinOutcome> remove() {
    return _run(() async {
      await ref.read(memberPinRepositoryProvider).clearMemberPin(memberId);
      _refreshStatus();
      return const MemberPinClosed('PIN removed.');
    });
  }

  /// "Send new PIN": texted to the phone on the record. The PIN never comes
  /// here; only the masked number, for the message.
  Future<MemberPinOutcome> sendSms() {
    return _run(() async {
      final String to = await ref
          .read(pinResetRequestsRepositoryProvider)
          .sendMemberPinSms(memberId);
      _refreshStatus();
      return MemberPinClosed(
        'New PIN queued by SMS to $to. If it does not arrive, it shows up '
        'again under Member requests.',
      );
    });
  }

  /// A new PIN also closes the member's Forgot-PIN request (a trigger on
  /// `member_pins`), so the request list and badge are stale too.
  void _refreshStatus() {
    // The sheet may have closed while the RPC was in flight.
    if (!ref.mounted) return;
    ref.invalidate(memberPinStatusProvider(memberId));
    ref.invalidate(pendingPinResetRequestsProvider);
    ref.invalidate(requestsBadgeCountProvider);
  }

  Future<MemberPinOutcome> _run(
    Future<MemberPinOutcome> Function() action,
  ) async {
    if (state.busy) {
      return const MemberPinFailed(
        AppFailure(FailureKind.invalid, 'That change is already saving.'),
      );
    }
    state = state.copyWith(busy: true, error: () => null);
    try {
      final MemberPinOutcome outcome = await action();
      if (ref.mounted && outcome is! MemberPinRevealed) {
        state = state.copyWith(busy: false);
      }
      return outcome;
    } catch (error, stackTrace) {
      final AppFailure failure = rpcFailure(error, stackTrace);
      if (ref.mounted) {
        state = state.copyWith(busy: false, error: () => failure.message);
      }
      return MemberPinFailed(failure);
    }
  }
}

final memberPinSheetProvider = NotifierProvider.autoDispose
    .family<MemberPinSheet, MemberPinSheetState, String>(MemberPinSheet.new);
