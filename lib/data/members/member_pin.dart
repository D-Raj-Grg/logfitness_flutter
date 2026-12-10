// What the desk may know about a member's LOG Fitness app PIN -- never the
// PIN itself. Mirrors `member_pin_status(p_member_id)`'s jsonb
// (`logfitness_saas/supabase/migrations/20261109120000_member_pin.sql`) and
// the console's `MemberPinStatus` (`lib/db/member-pin.ts`).
//
// The PIN is a bcrypt hash in `member_pins`, which no client can read. A PIN
// the database generates comes back once, in `set_member_pin`'s response, and
// is deliberately not part of any model here: it is a `String?` handed
// straight to the one sheet that shows it (`member_pin_sheet.dart`).
import 'package:freezed_annotation/freezed_annotation.dart';

part 'member_pin.freezed.dart';
part 'member_pin.g.dart';

@freezed
abstract class MemberPinStatus with _$MemberPinStatus {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory MemberPinStatus({
    @Default(false) bool hasPin,

    /// Set only while the member is locked out after too many wrong PINs.
    DateTime? lockedUntil,
    DateTime? setAt,
  }) = _MemberPinStatus;

  factory MemberPinStatus.fromJson(Map<String, dynamic> json) =>
      _$MemberPinStatusFromJson(json);
}
