// What members asked the gym for, and the desk's answers -- the reads and
// writes behind the Requests destination and the member profile's request
// panel. The console's `/members/requests` page, `renewal-request-actions.tsx`
// and `app/(app)/members/actions.ts#handleRenewalRequest`.
//
// Polling, not realtime (global constraints): the lists are re-read when the
// screen opens, on pull-to-refresh and every 45 s while the Requests
// destination is on screen and the app is in the foreground. The timer lives
// in the screen (`requests_screen.dart`); these are the things it refreshes.
//
// Declared with manual providers rather than `@riverpod`, the same choice
// `member_admin_controller.dart` makes, to stay out of the codegen graph.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/requests/renewal_request.dart';
import 'package:logfitness_flutter/data/requests/renewal_requests_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

/// No automatic retry: a failed list shows its error with a Retry button and
/// the poll tries again on its own clock, so a second, invisible backoff loop
/// would only double the requests.
Duration? _noRetry(int retryCount, Object error) => null;

/// How often the open Requests screen re-reads its lists. The console's
/// fallback interval. A provider so a test can shrink it.
final requestsPollIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 45),
);

/// Everyone waiting for a renewal, newest ask first, in the branch scope.
final pendingRenewalRequestsProvider =
    FutureProvider.autoDispose<List<PendingRenewalRequest>>((ref) {
      final BranchScope scope = ref.watch(branchScopeProvider);
      return ref
          .watch(renewalRequestsRepositoryProvider)
          .listPendingRenewalRequests(branchIds: scope.effectiveBranchIds);
    }, retry: _noRetry);

/// One member's requests, newest first, for the profile panel.
final memberRenewalRequestsProvider = FutureProvider.autoDispose
    .family<List<RenewalRequest>, String>((ref, String memberId) {
      return ref
          .watch(renewalRequestsRepositoryProvider)
          .listRenewalRequestsForMember(memberId);
    }, retry: _noRetry);

/// The number on the Requests destination: pending renewals in the branch
/// scope.
///
/// A failed count is 0, not an error -- the console's badge "renders nothing
/// rather than taking the list down with it", and here the list is the whole
/// side menu.
final requestsBadgeCountProvider = FutureProvider.autoDispose<int>((ref) async {
  try {
    final BranchScope scope = ref.watch(branchScopeProvider);
    return await ref
        .watch(renewalRequestsRepositoryProvider)
        .countPendingRenewalRequests(branchIds: scope.effectiveBranchIds);
  } catch (_) {
    return 0;
  }
}, retry: _noRetry);

/// The badge hook for the Requests destination
/// (`StaffDestination.badge`). Null while loading, which hides the badge.
int? requestsBadge(WidgetRef ref) =>
    ref.watch(requestsBadgeCountProvider).value;

/// Re-reads everything a request list or count shows. Called by the poll, by
/// pull-to-refresh and after every successful answer.
void refreshMemberRequests(WidgetRef ref) {
  ref.invalidate(pendingRenewalRequestsProvider);
  ref.invalidate(requestsBadgeCountProvider);
}

/// [mapError], except that a `42501` refusal keeps the database's own
/// sentence.
///
/// The global mapper replaces a refusal with a generic "outside your branches
/// or role" line. These RPCs raise their refusals with a sentence written for
/// the desk ("This member's app account is also a staff login; a PIN cannot
/// be set"), and the console shows it verbatim (`rpcErrorMessage`), so it is
/// kept -- still marked as a refusal.
AppFailure rpcFailure(Object error, [StackTrace? stackTrace]) {
  final AppFailure mapped = mapError(error, stackTrace);
  final Object? cause = mapped.cause;
  if (mapped.isRefusal &&
      cause is PostgrestException &&
      cause.message.trim().isNotEmpty) {
    return AppFailure(
      FailureKind.refused,
      cause.message.trim(),
      cause: cause,
      code: mapped.code,
    );
  }
  return mapped;
}

/// The result of one answer to a request.
sealed class RequestActionOutcome {
  const RequestActionOutcome();
}

class RequestActionSucceeded extends RequestActionOutcome {
  const RequestActionSucceeded(this.message);

  /// The console's toast, verbatim.
  final String message;
}

class RequestActionFailed extends RequestActionOutcome {
  const RequestActionFailed(this.failure);

  final AppFailure failure;
}

/// The desk's answers to member requests. `true` while one is in flight.
///
/// Nothing is dropped from a list optimistically: a list is re-read only after
/// the database said yes, so a refusal (another branch's member, a request
/// someone else already closed) leaves the row where it was.
class RequestActions extends Notifier<bool> {
  @override
  bool build() => false;

  /// "Mark done": the request was settled some other way than renewing here.
  Future<RequestActionOutcome> markRenewalDone({
    required String requestId,
    required String memberId,
  }) => _handle(requestId, memberId, RenewalRequestStatus.done, null);

  /// "Reject request", with an optional note the member never sees.
  Future<RequestActionOutcome> rejectRenewal({
    required String requestId,
    required String memberId,
    String? note,
  }) => _handle(requestId, memberId, RenewalRequestStatus.rejected, note);

  Future<RequestActionOutcome> _handle(
    String requestId,
    String memberId,
    RenewalRequestStatus status,
    String? note,
  ) {
    return _run(() async {
      await ref
          .read(renewalRequestsRepositoryProvider)
          .handleRenewalRequest(requestId, status, note: note);
      ref.invalidate(memberRenewalRequestsProvider(memberId));
      return status == RenewalRequestStatus.done
          ? 'Marked done.'
          : 'Request rejected.';
    });
  }

  Future<RequestActionOutcome> _run(Future<String> Function() action) async {
    if (state) {
      return const RequestActionFailed(
        AppFailure(FailureKind.invalid, 'That change is already saving.'),
      );
    }
    state = true;
    try {
      final String message = await action();
      ref.invalidate(pendingRenewalRequestsProvider);
      ref.invalidate(requestsBadgeCountProvider);
      return RequestActionSucceeded(message);
    } catch (error, stackTrace) {
      return RequestActionFailed(rpcFailure(error, stackTrace));
    } finally {
      state = false;
    }
  }
}

final requestActionsProvider = NotifierProvider<RequestActions, bool>(
  RequestActions.new,
);
