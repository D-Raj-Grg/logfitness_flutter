// One fee of the gym's fees catalogue: a charge on top of a plan price, such as
// registration or a member card. Mirrors `public.fees`
// (`logfitness_saas/supabase/migrations/20261027100000_fee_catalogue.sql`).
//
// Generated like every other row model (freezed + json_serializable, snake_case
// off build.yaml). A missing column or an unknown `charge_rule` fails the
// decode loudly rather than defaulting; `plan_ids` is `not null default '{}'`
// in the table, so it is always present.
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

part 'fee.freezed.dart';
part 'fee.g.dart';

@freezed
abstract class Fee with _$Fee {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory Fee({
    required String id,
    required String orgId,
    required String name,
    required FeeChargeRule chargeRule,
    // Money is integer paisa end to end. Never a double, never converted here.
    required int amountPaisa,
    // On for every plan, including plans created later. `planIds` is then empty.
    required bool allPlans,
    required List<String> planIds,
    required bool isActive,
    required int sortOrder,
  }) = _Fee;

  const Fee._();

  factory Fee.fromJson(Map<String, dynamic> json) => _$FeeFromJson(json);

  /// One PostgREST row of `public.fees`. Same decode as [Fee.fromJson]; the
  /// name stays because the repository and its tests already say "row".
  factory Fee.fromRow(Map<String, dynamic> row) => Fee.fromJson(row);

  /// Whether this fee reaches [planId]. Mirrors `sale_fees()`:
  /// `all_plans or plan = any(plan_ids)`. Active-ness is the caller's filter.
  bool appliesTo(String planId) => allPlans || planIds.contains(planId);
}
