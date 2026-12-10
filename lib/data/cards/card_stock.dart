// Mirrors the printed-card tables and the view the cards screen reads. A gym
// buys blank RFID cards and prints a number on each ("NO. 0004"); each one is a
// row in `card_stock`, and the number is that card's name for the rest of its
// life -- the desk finds, hands out, takes back and re-issues a card by it. See
// `logfitness_saas/supabase/migrations/20261108100000_card_stock.sql`, and
// `20261108100220_card_stock_balance_review_fixes.sql` for the view as it now
// stands.
//
// TWO SHAPES, BECAUSE THE DATABASE HAS TWO
//
//  * [CardStock] is the `card_stock` table row the three write RPCs return.
//  * [CardStockOverview] is `card_stock_overview`, which is what the list
//    reads: the same card with who is holding it folded in.
//
// `qr_token` is deliberately in neither. It is the secret a card's balance link
// is signed with; the view dropped it on purpose (nothing on screen needs it)
// and the RPCs return it only because they return the whole row. A field that
// is never declared cannot be logged or rendered by accident.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'card_stock.freezed.dart';
part 'card_stock.g.dart';

/// What the list shows for a card: its stored status, except that a card in
/// somebody's hand is `assigned`. Computed by the view, not stored -- so it is
/// not [CardStockStatus], and the two must not be confused (see that enum).
enum CardStockEffectiveStatus {
  @JsonValue('assigned')
  assigned,
  @JsonValue('free')
  free,
  @JsonValue('lost')
  lost,
  @JsonValue('retired')
  retired,
}

/// Who holds a numbered card right now. `staff` is a staff card: the name is
/// never given for those (`member_cards` is readable by all staff, the other is
/// not), so the row says only that it is one.
enum CardStockHolderKind {
  @JsonValue('member')
  member,
  @JsonValue('staff')
  staff,
}

/// One `card_stock` row, as the write RPCs return it.
@freezed
abstract class CardStock with _$CardStock {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory CardStock({
    required String id,
    required String orgId,

    /// The printed number, 1 to 9999. Unique per org and immutable.
    required int cardNo,

    /// The chip inside, upper-case hex, once it has been linked.
    String? cardUid,
    required CardStockStatus status,

    /// Why it is lost or retired. Null for a free card.
    String? statusReason,
    String? batchId,
    String? designId,
    String? createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _CardStock;

  factory CardStock.fromJson(Map<String, dynamic> json) =>
      _$CardStockFromJson(json);
}

/// One row of `card_stock_overview`: a printed card, and who has it.
@freezed
abstract class CardStockOverview with _$CardStockOverview {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory CardStockOverview({
    required String id,
    required String orgId,
    required int cardNo,

    /// `format_card_no(card_no)`: "0004".
    required String cardNoText,
    String? cardUid,
    required CardStockStatus status,
    String? statusReason,
    String? batchId,
    String? designId,
    String? createdBy,
    required DateTime createdAt,
    required DateTime updatedAt,
    CardStockHolderKind? holderKind,
    required CardStockEffectiveStatus effectiveStatus,

    /// The member holding the card, when it is a member holding it.
    String? memberId,
    String? memberCode,
    String? holderName,
    DateTime? assignedAt,
  }) = _CardStockOverview;

  const CardStockOverview._();

  factory CardStockOverview.fromJson(Map<String, dynamic> json) =>
      _$CardStockOverviewFromJson(json);

  /// The chip has been tapped or typed in, so the readers know this number.
  bool get hasChip => cardUid != null;

  /// In somebody's hand (a member's or a staff member's).
  bool get isAssigned => effectiveStatus == CardStockEffectiveStatus.assigned;
}
