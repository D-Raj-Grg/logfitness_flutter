// Mirrors one `public.staff` row as the staff administration screens read it:
// the colleague an owner or manager is looking at, not the signed-in person
// (that is `current_staff.dart`, read through the `current_staff()` RPC).
//
// The columns are exactly the ones the console's `lib/db/staff.ts` selects.
// `listStaff` reads fewer of them than `getStaff`, so the three it leaves out
// are nullable here rather than defaulted into something that looks real.
//
// `auth_user_id` is deliberately absent. Nothing on these screens needs the
// account id, and the migration
// `20261210060000_staff_auth_user_id_not_client_writable.sql` (applied) makes
// it unwritable from any client: this app must never send it.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'staff_member.freezed.dart';
part 'staff_member.g.dart';

/// `staff.status`. `invited` means the row exists but nobody has signed up
/// with its email yet.
enum StaffStatus {
  @JsonValue('invited')
  invited('invited'),
  @JsonValue('active')
  active('active'),
  @JsonValue('inactive')
  inactive('inactive');

  const StaffStatus(this.wire);

  final String wire;

  String toDb() => wire;

  /// The console's `STATUS_LABELS` (`components/staff/staff-table.tsx`).
  String get label => switch (this) {
    StaffStatus.invited => 'Invited',
    StaffStatus.active => 'Active',
    StaffStatus.inactive => 'Deactivated',
  };
}

@freezed
abstract class StaffMember with _$StaffMember {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory StaffMember({
    required String id,
    required String fullName,
    required String email,
    String? phone,

    /// The base role. Kept equal to the picked role's `base_role` by the
    /// database (`a_staff_sync_role`).
    required StaffRole role,

    /// The gym role picked (`staff_roles.id`). `null` on a row that predates
    /// roles or whose custom role was deleted: such a person sits on the
    /// built-in role for [role] (see `resolveStaffRole`).
    String? roleId,

    /// Empty for an owner: owners work at every branch.
    @Default(<String>[]) List<String> branchIds,
    required StaffStatus status,

    /// Not read by `listStaff`.
    DateTime? invitedAt,
    DateTime? acceptedAt,

    /// Not read by `listStaff`.
    DateTime? createdAt,

    /// Set while they are in the trash: inactive, hidden from the team list,
    /// history kept (`a_staff_trash`).
    DateTime? deletedAt,
  }) = _StaffMember;

  factory StaffMember.fromJson(Map<String, dynamic> json) =>
      _$StaffMemberFromJson(json);
}
