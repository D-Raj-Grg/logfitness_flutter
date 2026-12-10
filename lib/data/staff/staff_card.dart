// Mirrors one `staff_cards` row: the RFID card a staff member taps at the
// door to clock in and out. See
// `logfitness_saas/supabase/migrations/20261104110000_staff_cards.sql`.
//
// Same shape and rules as a member's card (`member_card.dart`): a card is
// never deleted, revoking keeps the row with a reason, and at most one card
// per person is live. A UID is live for one holder across `staff_cards` and
// `member_cards` together, which `assign_staff_card` checks.
//
// Read with the console's `assigner:staff!staff_cards_assigned_by_fkey(full_name)`
// embed, so the tile can say who handed the card over.
import 'package:freezed_annotation/freezed_annotation.dart';

part 'staff_card.freezed.dart';
part 'staff_card.g.dart';

/// Lifts `full_name` out of the `assigner` embed. Null when the embed is
/// absent or the assigner has since been removed.
Object? _readAssignerName(Map<dynamic, dynamic> json, String key) {
  final Object? assigner = json['assigner'];
  return assigner is Map ? assigner['full_name'] : null;
}

@freezed
abstract class StaffCard with _$StaffCard {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory StaffCard({
    required String id,
    required String orgId,
    required String staffId,

    /// Upper-case hex, 8 to 20 characters -- the column's own check.
    required String cardUid,
    String? assignedBy,
    required DateTime assignedAt,
    DateTime? revokedAt,
    String? revokedBy,
    String? revokeReason,
    @JsonKey(readValue: _readAssignerName) String? assignerName,
  }) = _StaffCard;

  const StaffCard._();

  factory StaffCard.fromJson(Map<String, dynamic> json) =>
      _$StaffCardFromJson(json);

  /// Still clocks them in at the door.
  bool get isLive => revokedAt == null;
}
