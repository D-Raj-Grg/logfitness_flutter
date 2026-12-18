// The visitor log's write side.
//
// Every action reports its outcome rather than returning void into a widget
// that assumes success. The console shipped a bug on 2026-09-07 where an
// authorization refusal was discarded and a manager could not tell a refused
// write from a completed one; `AppFailure` exists to carry that refusal, and
// this controller exists to make sure something is holding it when it arrives.
//
// Widgets call controllers; controllers call repositories (PLANNING.md §6).
import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:logfitness_flutter/data/visitors/visitors_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/visitors/visitor_list_controller.dart';

part 'visitor_actions_controller.g.dart';

/// The result of one write. A screen either shows what changed or shows why
/// it did not; there is no third case.
sealed class VisitorActionResult {
  const VisitorActionResult();
}

class VisitorActionSucceeded extends VisitorActionResult {
  const VisitorActionSucceeded([this.visitorId]);

  final String? visitorId;
}

class VisitorActionFailed extends VisitorActionResult {
  const VisitorActionFailed(this.failure);

  final AppFailure failure;

  /// The database said the row is not in the state this screen thinks it is:
  /// `check_violation`, which is how `mark_visitor_arrived` answers "already
  /// marked arrived" and "only a visit booked in the app". Not the double-tap
  /// guard in [VisitorActions], which has no code -- that is this app declining
  /// to ask twice, and says nothing about the row.
  bool get isStaleRow => failure.code == '23514';

  /// The database refused this write. Worth distinguishing at the call site:
  /// role gating in this app is UX only (CLAUDE.md), so a refusal means the
  /// screen offered an action the caller was never allowed to take, and the
  /// message must say so rather than reading as a transient error.
  bool get isRefusal => failure.isRefusal;
}

/// Nothing was written: the log already has this number, under [existingName].
/// One entry per number, as the console keeps it -- the same person walking in
/// twice is one lead, not two rows to call back.
class VisitorPhoneTaken extends VisitorActionFailed {
  VisitorPhoneTaken(this.existingName)
    : super(
        AppFailure(
          FailureKind.invalid,
          '$existingName is already in the visitor log with this number.',
        ),
      );

  final String existingName;
}

/// Nothing was written: this phone already belongs to a member, and the
/// `public.visitors` trigger refused it. [failure]'s message is the database's
/// own (`Already a member: <name> (<code>)`); [memberId] is for an Open action.
class VisitorIsMember extends VisitorActionFailed {
  const VisitorIsMember(super.failure, this.memberId);

  final String memberId;
}

class _PhoneTaken implements Exception {
  const _PhoneTaken(this.existingName);

  final String existingName;
}

@riverpod
class VisitorActions extends _$VisitorActions {
  @override
  bool build() => false; // true while a write is in flight

  /// Logs a walk-in. Returns the new visitor's id on success.
  ///
  /// `visitedOn` may be left null, in which case the `set_visitor_defaults`
  /// trigger fills the org's own today -- Kathmandu's day is not UTC's, and
  /// the database is the only thing that knows the org's timezone. Pass it
  /// only when the desk is deliberately backdating this morning's log of
  /// yesterday's walk-in.
  Future<VisitorActionResult> log({
    required String orgId,
    required String branchId,
    required String fullName,
    required String phone,
    VisitorKind kind = VisitorKind.enquiry,
    DateTime? visitedOn,
    String? note,
    String? interestedPlanId,
  }) {
    return _run(() async {
      await _refuseTakenPhone(phone);
      final id = await ref.read(visitorsRepositoryProvider).insertVisitor(
            orgId: orgId,
            branchId: branchId,
            fullName: fullName,
            phone: phone,
            kind: kind,
            visitedOn: visitedOn,
            note: note,
            interestedPlanId: interestedPlanId,
          );
      return id;
    });
  }

  /// Edits a logged visitor. Only the fields passed are sent.
  ///
  /// `status` cannot be moved to `converted` here -- the repository throws
  /// rather than sending, because the database requires the member id and the
  /// timestamp to move with it. Use [convert].
  Future<VisitorActionResult> update(
    String visitorId, {
    Object? fullName = visitorFieldUnchanged,
    Object? phone = visitorFieldUnchanged,
    Object? kind = visitorFieldUnchanged,
    Object? visitedOn = visitorFieldUnchanged,
    Object? note = visitorFieldUnchanged,
    Object? interestedPlanId = visitorFieldUnchanged,
    Object? status = visitorFieldUnchanged,
  }) {
    return _run(() async {
      if (phone is String) {
        await _refuseTakenPhone(phone, excludingId: visitorId);
      }
      await ref.read(visitorsRepositoryProvider).updateVisitor(
            visitorId,
            fullName: fullName,
            phone: phone,
            kind: kind,
            visitedOn: visitedOn,
            note: note,
            interestedPlanId: interestedPlanId,
            status: status,
          );
      return visitorId;
    });
  }

  /// Someone who booked a visit in the app has walked in.
  ///
  /// The RPC dates the visit today, moves `new` to `contacted` and sends the
  /// welcome SMS if the gym's rule is on. It refuses anything but an app
  /// booking not yet marked arrived, and every refusal comes back as the
  /// database's own sentence in a [VisitorActionFailed].
  ///
  /// **A refusal does not drop the row** -- the list is only re-read after a
  /// write that succeeded. The one exception is "That visitor has already been
  /// marked arrived": another desk got there first, the row on this screen is
  /// stale, and re-reading is what makes the sentence true to look at. It is
  /// the same fact, not a fault, and the Arrived button should be gone.
  Future<VisitorActionResult> markArrived(String visitorId) async {
    final result = await _run(() async {
      await ref.read(visitorsRepositoryProvider).markVisitorArrived(visitorId);
      return visitorId;
    });
    if (result is VisitorActionFailed && result.isStaleRow) {
      await _refreshQuietly();
    }
    return result;
  }

  /// Marks a visitor as called back.
  Future<VisitorActionResult> markContacted(String visitorId) =>
      update(visitorId, status: VisitorStatus.contacted);

  /// Marks a visitor as not joining. Reversible -- a `lost` visitor who walks
  /// back in is still the same row, and can still be converted.
  Future<VisitorActionResult> markLost(String visitorId) =>
      update(visitorId, status: VisitorStatus.lost);

  /// Points a visitor at the member they became.
  ///
  /// Called *after* `register_member` has returned an id. The order matters:
  /// registering and then failing to link leaves a real member and a visitor
  /// still marked open, which is a correctable mistake, where refusing the
  /// registration because the link failed would lose the member entirely.
  /// That ordering decision is recorded upstream in
  /// `logfitness_saas/PLANNING.md` §4.
  Future<VisitorActionResult> convert({
    required String visitorId,
    required String memberId,
  }) {
    return _run(() async {
      await ref
          .read(visitorsRepositoryProvider)
          .convertVisitor(visitorId, memberId);
      return visitorId;
    });
  }

  /// Removes a visitor row. Owners only, enforced by RLS -- a non-owner gets
  /// a `42501` back, which surfaces as a refusal rather than silence.
  Future<VisitorActionResult> delete(String visitorId) {
    return _run(() async {
      await ref.read(visitorsRepositoryProvider).deleteVisitor(visitorId);
      return null;
    });
  }

  /// A lookup that fails throws, so nothing is written unchecked.
  Future<void> _refuseTakenPhone(String phone, {String? excludingId}) async {
    final name = await ref
        .read(visitorsRepositoryProvider)
        .findVisitorByPhone(phone, excludingId: excludingId);
    if (name != null) {
      throw _PhoneTaken(name);
    }
  }

  Future<VisitorActionResult> _run(Future<String?> Function() action) async {
    if (state) {
      // A double tap is not a second intent. Refusing here keeps a slow
      // network from logging the same walk-in twice.
      return const VisitorActionFailed(
        AppFailure(FailureKind.invalid, 'That is already being saved.'),
      );
    }

    state = true;
    final String? id;
    try {
      id = await action();
    } on _PhoneTaken catch (taken) {
      return VisitorPhoneTaken(taken.existingName);
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      final String? memberId = visitorIsMemberId(failure);
      return memberId == null
          ? VisitorActionFailed(failure)
          : VisitorIsMember(failure, memberId);
    } finally {
      state = false;
    }
    // The log is the screen behind every one of these actions, so it is always
    // stale afterwards -- and so is the count of bookings still `new`, which
    // every status move changes. Not awaited: the write has landed, so a
    // re-read that fails or hangs must not report the save as failed and get
    // the same walk-in logged twice. The list shows its own failure.
    unawaited(_refreshQuietly());
    return VisitorActionSucceeded(id);
  }

  /// A re-read the person did not ask for, after a write or after a refusal
  /// that proved the screen stale. Failing to do it is not worth a second
  /// message on top of the outcome already being reported.
  Future<void> _refreshQuietly() async {
    try {
      ref.invalidate(newAppBookingsCountProvider);
      await ref.read(visitorListProvider.notifier).refresh();
    } catch (_) {
      // The list reports its own failure through its AsyncValue.
    }
  }
}
