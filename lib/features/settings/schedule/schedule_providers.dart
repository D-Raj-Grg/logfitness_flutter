// Reads and writes behind Settings -> Gym schedule. Hand-written, matching the
// preferences providers.
//
// Dart twin of `logfitness_saas/app/(app)/settings/schedule/actions.ts`: one
// method per server action, with the success and refusal sentences copied
// rather than rewritten, so an owner who sets the schedule on a laptop and
// checks it on a phone is told the same thing both times.
//
// Every write reports its outcome. A refusal is a live possibility on each of
// them (`42501` for anyone but an owner or manager), and a write that returns
// void into a widget that assumes success is the 2026-09-07 console bug.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/orgs/org_schedule.dart';
import 'package:logfitness_flutter/data/orgs/org_schedule_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// The weekdays the gym is closed, or null when the org row is hidden or the
/// session has no org claim.
final FutureProvider<List<int>?> orgWeeklyOffProvider =
    FutureProvider<List<int>?>((Ref ref) async {
      final String? orgId = ref.watch(claimsProvider)?.orgId;
      if (orgId == null) return null;
      return ref.watch(orgScheduleRepositoryProvider).weeklyOff(orgId);
    });

/// Every holiday, soonest first.
final FutureProvider<List<OrgHoliday>> orgHolidaysProvider =
    FutureProvider<List<OrgHoliday>>(
      (Ref ref) => ref.watch(orgScheduleRepositoryProvider).listOrgHolidays(),
    );

/// The result of one schedule write. A screen either says what changed or says
/// why it did not; there is no third case.
sealed class ScheduleActionResult {
  const ScheduleActionResult();
}

class ScheduleActionSucceeded extends ScheduleActionResult {
  const ScheduleActionSucceeded(this.message);

  /// Shown as written, in the console's own words.
  final String message;
}

class ScheduleActionFailed extends ScheduleActionResult {
  const ScheduleActionFailed(this.failure);

  final AppFailure failure;
}

/// The console's `message()` for this page: its own sentence for the two codes
/// it knows, and the database's words for anything else.
AppFailure scheduleFailure(Object error, [StackTrace? stackTrace]) {
  final AppFailure failure = mapError(error, stackTrace);
  switch (failure.code) {
    case '42501':
      return AppFailure(
        FailureKind.refused,
        'Only an owner or manager can change the gym schedule.',
        cause: failure.cause,
        code: failure.code,
      );
    case '23505':
      return AppFailure(
        FailureKind.duplicate,
        'A holiday is already set for that date.',
        cause: failure.cause,
        code: failure.code,
      );
  }
  return failure;
}

/// `true` while a write is in flight. One at a time: a second tap is not a
/// second intent.
///
/// Not auto-disposed (a hand-written `NotifierProvider` is not), for the reason
/// `send_message_controller.dart` writes out: an RPC outlives a frame, and a
/// write notifier nobody watches would resume on a dead `Ref`.
class ScheduleActions extends Notifier<bool> {
  @override
  bool build() => false;

  OrgScheduleRepository get _repository =>
      ref.read(orgScheduleRepositoryProvider);

  /// Save the weekly days off, as ISO weekdays (1 Monday to 7 Sunday).
  Future<ScheduleActionResult> saveWeeklyOff(List<int> days) {
    return _run(() async {
      await _repository.setWeeklyOff(days);
      ref.invalidate(orgWeeklyOffProvider);
      return 'Weekly days off saved.';
    });
  }

  Future<ScheduleActionResult> addHoliday(DateTime onDate, String name) {
    return _run(() async {
      await _repository.addOrgHoliday(onDate, name);
      ref.invalidate(orgHolidaysProvider);
      return 'Holiday added.';
    });
  }

  Future<ScheduleActionResult> removeHoliday(String id) {
    return _run(() async {
      await _repository.removeOrgHoliday(id);
      ref.invalidate(orgHolidaysProvider);
      return 'Holiday removed.';
    });
  }

  Future<ScheduleActionResult> _run(Future<String> Function() action) async {
    if (state) {
      return const ScheduleActionFailed(
        AppFailure(FailureKind.invalid, 'That is already being saved.'),
      );
    }

    state = true;
    try {
      return ScheduleActionSucceeded(await action());
    } catch (error, stackTrace) {
      return ScheduleActionFailed(scheduleFailure(error, stackTrace));
    } finally {
      state = false;
    }
  }
}

final NotifierProvider<ScheduleActions, bool> scheduleActionsProvider =
    NotifierProvider<ScheduleActions, bool>(ScheduleActions.new);
