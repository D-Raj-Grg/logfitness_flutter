// Mirrors `public.membership_plans`. See
// `logfitness_saas/supabase/migrations/20260905120200_membership_plans.sql`,
// plus `freeze_days` (`20261209130000_plan_freeze_days.sql`).
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'membership_plan.freezed.dart';
part 'membership_plan.g.dart';

@freezed
abstract class MembershipPlan with _$MembershipPlan {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory MembershipPlan({
    required String id,
    required String orgId,
    required String name,
    String? description,
    required PlanType planType,
    int? durationDays,
    int? sessionCount,
    // Money is integer paisa end to end. Never a double, never converted here.
    required int pricePaisa,
    // The legacy joining fee. Charged only while the org's
    // `fee_catalogue_enabled` is false; the fees catalogue replaces it.
    required int signupFeePaisa,
    required List<String> branchIds,
    required bool isActive,
    // Free freeze days a membership on this plan may take, once (0..30); 0
    // means the plan cannot be frozen. One freeze is still at most 7 days. A
    // membership copies it at sale, so editing it here never takes a freeze
    // away from someone who already paid. Defaulted so a row from before the
    // column existed reads as "cannot be frozen" -- the safe answer.
    @Default(0) int freezeDays,
    required int sortOrder,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _MembershipPlan;

  factory MembershipPlan.fromJson(Map<String, dynamic> json) =>
      _$MembershipPlanFromJson(json);
}
