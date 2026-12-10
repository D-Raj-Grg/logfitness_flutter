// "In the gym now", and the Check out behind it.
//
// The roster is the console's section of the same name on its check-in page:
// who is inside right now, newest arrival first, one Check out per row. Both
// halves exist only for a gym that records check-out (`track_check_out`, off
// unless the owner turned it on -- see `trackCheckOutProvider`). Without exit
// check-outs the roster only ever grows and every visit looks like it never
// ended, so a gym that does not record them neither sees the list nor has it
// queried, and a stale tab cannot close a visit behind the setting's back.
//
// Declared with manual providers rather than `@riverpod`, the same choice
// `check_in_controller.dart` makes, to stay out of the codegen graph.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/attendance/attendance_repository.dart';
import 'package:logfitness_flutter/data/attendance/attendance_rpc_results.dart';
import 'package:logfitness_flutter/data/attendance/in_gym_row.dart';
import 'package:logfitness_flutter/data/orgs/orgs_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/attendance/attendance_log_controller.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

/// The console's `checkOut` refusals and answers, word for word.
const String kCheckOutOffMessage = 'Check-out is turned off for this gym.';
const String kAlreadyCheckedOutMessage = 'They were already checked out.';
const String kCheckedOutMessage = 'Checked out.';

/// Who is inside right now, for the branches this session is looking at.
///
/// Empty *without asking the database* when the gym does not record check-out:
/// the console does not query it either ("the roster only ever grows"). A
/// selected branch narrows it; an owner on the aggregate view passes no filter
/// and lets RLS bound the answer (`BranchScope.effectiveBranchIds`).
final FutureProvider<List<InGymRow>> inGymNowProvider =
    FutureProvider.autoDispose<List<InGymRow>>((Ref ref) async {
      final bool tracking = await ref.watch(trackCheckOutProvider.future);
      if (!tracking) {
        return const <InGymRow>[];
      }

      final BranchScope scope = ref.watch(branchScopeProvider);
      return ref
          .watch(attendanceRepositoryProvider)
          .inGymNow(branchIds: scope.effectiveBranchIds);
    });

/// What came back from trying to check someone out.
sealed class CheckOutOutcome {
  const CheckOutOutcome();
}

/// The visit is closed.
class CheckedOut extends CheckOutOutcome {
  const CheckedOut();
}

/// Someone else closed it first (another desk, or the exit reader). Not an
/// error: the person is out, which is what was asked for. The console shows
/// [kAlreadyCheckedOutMessage] under the row.
class AlreadyCheckedOut extends CheckOutOutcome {
  const AlreadyCheckedOut();
}

class CheckOutFailed extends CheckOutOutcome {
  const CheckOutFailed(this.failure);

  final AppFailure failure;
}

/// Closes visits. State is the set of visits being closed right now, so a row
/// shows its own "Saving..." and a failure names the row it belongs to rather
/// than taking over the whole roster (the console gives every row its own
/// action state for the same reason).
class CheckOutController extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  /// Checks one visit out.
  ///
  /// [memberId], when known, also re-reads that member's visit history so an
  /// open profile shows the Out time it did not have a moment ago.
  Future<CheckOutOutcome> checkOut(
    String attendanceId, {
    String? memberId,
  }) async {
    if (state.contains(attendanceId)) {
      // Not idempotent in effect: a second tap races the first and the loser
      // is told the person was already out.
      return const CheckOutFailed(
        AppFailure(FailureKind.invalid, 'That check-out is already saving.'),
      );
    }

    state = <String>{...state, attendanceId};
    try {
      // A stale tab, or a roster left open while the owner switched the
      // setting off. The console refuses the same way, on the server.
      final bool tracking = await ref.read(trackCheckOutProvider.future);
      if (!tracking) {
        return const CheckOutFailed(
          AppFailure(FailureKind.invalid, kCheckOutOffMessage),
        );
      }

      final CheckOutResult result = await ref
          .read(attendanceRepositoryProvider)
          .checkOutMember(attendanceId);

      if (memberId != null) {
        // The member's Attendance tab and "Who came" both read the paged log,
        // and a check-out changes the Out time on either.
        ref.invalidate(attendanceLogProvider);
      }
      // Re-read, and waited for: the roster keeps showing the people still
      // inside while it does, and the row's button stays disabled until the
      // person is gone from it instead of inviting a second tap.
      ref.invalidate(inGymNowProvider);
      try {
        await ref.read(inGymNowProvider.future);
      } catch (_) {
        // The check-out itself succeeded. A failed re-read shows on the roster
        // as its own failure, with its own retry.
      }

      return result.ok ? const CheckedOut() : const AlreadyCheckedOut();
    } catch (error, stackTrace) {
      return CheckOutFailed(mapError(error, stackTrace));
    } finally {
      state = <String>{...state}..remove(attendanceId);
    }
  }
}

final NotifierProvider<CheckOutController, Set<String>>
checkOutControllerProvider = NotifierProvider<CheckOutController, Set<String>>(
  CheckOutController.new,
);
