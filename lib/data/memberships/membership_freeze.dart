// One row of `public.membership_freezes` -- the history behind the Freezes
// section of a member's profile. See
// `logfitness_saas/supabase/migrations/20261202100000_freeze_until.sql`.
//
// Written only by a trigger on `memberships`, so freeze, unfreeze, the nightly
// sweep and cancel all record history without each RPC remembering to. The app
// only ever reads it (staff-read RLS), which is why the factory is `fromRow`
// and there is nothing here to write back.
//
// Complete only from 2026-12-02: a freeze before that survives only as
// `memberships.frozen_days`, which is why the profile's "total days frozen"
// comes from the memberships and not from summing these rows.
//
// The Dart counterpart of what the console's `listFreezesForMember`
// (`logfitness_saas/lib/db/memberships.ts`) selects: the columns below plus
// the plan the freeze paused, embedded as
// `membership:memberships!membership_freezes_membership_fkey(plan_name)`.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/format/plain_date.dart';

part 'membership_freeze.freezed.dart';
part 'membership_freeze.g.dart';

/// The columns `listFreezesForMember` asks PostgREST for. Kept beside the model
/// that decodes them, so the two cannot drift apart.
const String kMembershipFreezeSelect =
    'id, membership_id, frozen_on, planned_until, resumed_on, days, ended_by, '
    'notes, created_at, '
    'membership:memberships!membership_freezes_membership_fkey(plan_name)';

@freezed
abstract class MembershipFreeze with _$MembershipFreeze {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory MembershipFreeze({
    required String id,
    required String membershipId,
    // `date` columns: calendar days, pinned to UTC midnight.
    @PlainDateConverter() required DateTime frozenOn,

    /// The resume date chosen when the freeze was booked. Null for a freeze
    /// that had no end date (made before 2026-12-09).
    @NullablePlainDateConverter() DateTime? plannedUntil,

    /// Set when the freeze ends. Null while it is running.
    @NullablePlainDateConverter() DateTime? resumedOn,

    /// Days paused. Null while the freeze is running; once it ends, exactly
    /// what was added to the end date (nothing, for a cancelled membership).
    int? days,

    /// `auto`, `staff` or `cancelled`; null while running. Kept as the text
    /// the column holds -- it is a `check` list, not a Postgres enum -- so a
    /// value a newer backend adds still decodes and reads as "--".
    String? endedBy,
    String? notes,
    required DateTime createdAt,

    /// The plan this freeze paused, from the embedded membership row. Null
    /// when the embed came back empty.
    String? planName,
  }) = _MembershipFreeze;

  const MembershipFreeze._();

  factory MembershipFreeze.fromJson(Map<String, dynamic> json) =>
      _$MembershipFreezeFromJson(json);

  /// Decodes one PostgREST row, lifting the embedded `membership.plan_name`
  /// up to [planName].
  factory MembershipFreeze.fromRow(Map<String, dynamic> row) {
    final Object? membership = row['membership'];
    return MembershipFreeze.fromJson(<String, dynamic>{
      ...row,
      'plan_name': membership is Map<String, dynamic>
          ? membership['plan_name']
          : null,
    });
  }

  /// True while the freeze is running.
  bool get isOpen => resumedOn == null;

  /// The day it resumes -- or did. Null for an open-ended freeze.
  DateTime? get resumes => resumedOn ?? plannedUntil;

  /// Days this freeze accounts for, as the console's `freezeDays()` counts
  /// them. [today] is the org's today, never the phone's.
  ///
  /// A closed freeze counts what it credited. A running one with a resume
  /// date counts the booked length; one without counts only what has elapsed.
  int daysAt(DateTime today) {
    if (resumedOn != null) {
      return days ?? 0;
    }
    final DateTime? planned = plannedUntil;
    if (planned != null) {
      return planned.difference(frozenOn).inDays;
    }
    final int elapsed = today.difference(frozenOn).inDays;
    return elapsed < 0 ? 0 : elapsed;
  }

  /// Days left until it resumes by itself; null when there is no resume date.
  int? daysLeftAt(DateTime today) {
    final DateTime? planned = plannedUntil;
    if (resumedOn != null || planned == null) {
      return null;
    }
    final int left = planned.difference(today).inDays;
    return left < 0 ? 0 : left;
  }
}
