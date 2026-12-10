// The card writes: link a chip to a printed number, hand a numbered card to a
// member, mark a card lost, retired or found.
//
// The same shape as `member_admin_controller.dart` -- a plain `Notifier<bool>`
// that is `true` while a write is in flight, returning a sealed outcome rather
// than throwing -- so a sheet handles it the way every other write is handled.
//
// WHAT IS CHECKED HERE AND WHAT IS NOT. The sentences below that start before
// a round trip (a chip that is not hex, a lost card with no reason) are
// transcribed from the console's zod schemas (`lib/validation/cards.ts`) and
// exist to save the trip; they are not the rule. The database repeats every one
// of them, and everything it knows that this cannot -- a card in someone's
// hand, a chip that is already another number, a member in another branch --
// arrives as the RPC's own sentence and is shown as written.
//
// NOTHING IS OPTIMISTIC. The lists are invalidated on success and left alone on
// failure, so a card the database refused to change is still on screen,
// unchanged, with the refusal beside it.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/cards/card_stock_repository.dart';
import 'package:logfitness_flutter/data/members/member_card.dart';
import 'package:logfitness_flutter/data/members/member_cards_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/card_no.dart';
import 'package:logfitness_flutter/features/cards/card_list_controllers.dart';
import 'package:logfitness_flutter/features/cards/card_lookups.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';
import 'package:logfitness_flutter/features/members/member_detail_controller.dart';

/// The result of one card write.
sealed class CardActionOutcome {
  const CardActionOutcome();
}

class CardActionSucceeded extends CardActionOutcome {
  const CardActionSucceeded(this.message);

  /// What the desk is told: "Chip linked to NO. 0004."
  final String message;
}

class CardActionFailed extends CardActionOutcome {
  const CardActionFailed(this.failure);

  final AppFailure failure;

  bool get isRefusal => failure.isRefusal;
}

/// The longest reason the console accepts.
const int kCardStatusReasonMax = 500;

class CardActions extends Notifier<bool> {
  @override
  bool build() => false; // true while a write is in flight

  /// Tells printed card [cardNo] which chip is inside it.
  Future<CardActionOutcome> linkChip({
    required int cardNo,
    required String cardUid,
  }) {
    final String uid = normalizeCardUid(cardUid);
    if (!isValidCardUid(uid)) {
      return Future<CardActionOutcome>.value(_invalidUid);
    }

    return _run(() async {
      await ref
          .read(cardStockRepositoryProvider)
          .linkCardStockUid(cardNo: cardNo, cardUid: uid);
      return 'Chip linked to ${cardLabel(cardNo)}.';
    });
  }

  /// Hands printed card [cardNo] to a member.
  ///
  /// [cardUid] is only for a card whose chip has not been linked yet: the RPC
  /// links it on the way. [replace] revokes a card the member already holds;
  /// without it the RPC refuses.
  Future<CardActionOutcome> assign({
    required String memberId,
    required int cardNo,
    String? cardUid,
    bool replace = false,
  }) {
    String? uid;
    if (cardUid != null && cardUid.trim().isNotEmpty) {
      uid = normalizeCardUid(cardUid);
      if (!isValidCardUid(uid)) {
        return Future<CardActionOutcome>.value(_invalidUid);
      }
    }

    return _run(() async {
      await ref
          .read(cardStockRepositoryProvider)
          .assignCardStockToMember(
            memberId: memberId,
            cardNo: cardNo,
            cardUid: uid,
            replace: replace,
          );
      // What the member's own screens show of their card.
      ref.invalidate(memberLiveCardProvider(memberId));
      ref.invalidate(memberProfileProvider(memberId));
      return '${cardLabel(cardNo)} assigned.';
    });
  }

  /// Lost, retired, or found again ([CardStockStatus.free]).
  Future<CardActionOutcome> setStatus({
    required int cardNo,
    required CardStockStatus status,
    String? reason,
  }) {
    final String? trimmed = reason?.trim();
    if (status != CardStockStatus.free &&
        (trimmed == null || trimmed.isEmpty)) {
      return Future<CardActionOutcome>.value(
        CardActionFailed(
          AppFailure(
            FailureKind.invalid,
            'Say why the card is being marked ${status.wire}',
          ),
        ),
      );
    }
    if (trimmed != null && trimmed.length > kCardStatusReasonMax) {
      return Future<CardActionOutcome>.value(
        const CardActionFailed(
          AppFailure(
            FailureKind.invalid,
            'Keep the reason to $kCardStatusReasonMax characters',
          ),
        ),
      );
    }

    return _run(() async {
      await ref
          .read(cardStockRepositoryProvider)
          .setCardStockStatus(cardNo: cardNo, status: status, reason: trimmed);
      final String label = cardLabel(cardNo);
      return status == CardStockStatus.free
          ? '$label is back in the free pile.'
          : '$label marked ${status.wire}.';
    });
  }

  static const CardActionFailed _invalidUid = CardActionFailed(
    AppFailure(FailureKind.invalid, kCardUidMessage),
  );

  Future<CardActionOutcome> _run(Future<String> Function() action) async {
    if (state) {
      return const CardActionFailed(
        AppFailure(FailureKind.invalid, 'That change is already saving.'),
      );
    }

    state = true;
    try {
      final String message = await action();
      _refreshViews();
      return CardActionSucceeded(message);
    } catch (error, stackTrace) {
      return CardActionFailed(mapError(error, stackTrace));
    } finally {
      state = false;
    }
  }

  /// Reads both Cards lists again, for a change made somewhere this controller
  /// did not see: the member's profile pushed over the Cards screen, where the
  /// desk may have revoked, assigned or edited. A widget asks the controller,
  /// not the providers (PLANNING.md section 6).
  void refreshLists() => refreshCardLists(ref);

  /// Every screen that shows a card's number, chip or holder. Only on
  /// success: a refused write leaves what the desk was looking at alone.
  void _refreshViews() {
    refreshCardLists(ref);
    ref
      ..invalidate(cardStockLookupProvider)
      // The RPCs clear the matching unknown taps.
      ..invalidate(unassignedCardScansProvider);
  }
}

final cardActionsProvider = NotifierProvider<CardActions, bool>(
  CardActions.new,
);
