// Mirrors one row of `public.member_card_holders`: a member, and the card they
// hold, printed or not. Most members still carry an older chip linked straight
// to them before printed cards existed, and `card_stock` knows nothing of
// those, so counting printed stock alone made "Assigned 1" read as if almost
// nobody had a card. This view answers the desk's real question: who holds a
// card, is it a printed one or an old one, and which current members have
// none. See `logfitness_saas/supabase/migrations/20261202120000_member_card_holders.sql`.
//
// One row per member who either holds a live card or is current (active or
// frozen); archived members are left out by the view.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'card_holder.freezed.dart';
part 'card_holder.g.dart';

/// Which kind of card a member holds.
///
///  * `printed` -- a numbered card from stock;
///  * `old` -- a chip linked straight to them, with no number on it;
///  * `none` -- a current member with no card at all.
enum CardHolderKind {
  @JsonValue('printed')
  printed,
  @JsonValue('old')
  old,
  @JsonValue('none')
  none,
}

@freezed
abstract class CardHolder with _$CardHolder {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory CardHolder({
    required String memberId,
    required String orgId,
    required String homeBranchId,
    required String fullName,
    required String memberCode,
    required String phone,
    required MemberStatus memberStatus,

    /// The live card's chip. Null for [CardHolderKind.none].
    String? cardUid,
    DateTime? cardSince,

    /// The printed number, for [CardHolderKind.printed] only.
    int? cardNo,
    String? cardNoText,
    required CardHolderKind cardKind,
  }) = _CardHolder;

  factory CardHolder.fromJson(Map<String, dynamic> json) =>
      _$CardHolderFromJson(json);
}
