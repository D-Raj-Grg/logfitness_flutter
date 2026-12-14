// The auth controller and the `principalProvider` it keeps in sync. Both
// live here (rather than split across files) because they are the one
// public surface screens and the router are meant to read -- see
// PLANNING.md §6 ("A repository is the only thing that touches `supabase`.
// Controllers call repositories; widgets call controllers.").
import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/auth/auth_repository.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/features/auth/auth_error_text.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'auth_controller.freezed.dart';
part 'auth_controller.g.dart';

/// What the signed-in account actually is, resolved in the order PLANNING.md
/// §5 specifies: claims on the token first (no network round trip), then
/// `current_staff()`, then "not linked".
///
/// Gym Tross is staff-only. There is no member case: a session whose claims
/// say "member" is signed out on the spot (see [turnAwayNonStaff]) and
/// resolves to [Principal.signedOut], so it never reaches a shell.
///
/// [Principal.staffPendingRefresh] exists because `current_staff()` is
/// readable before the JWT carries claims: it lets the app tell "linked, but
/// this token predates it -- refresh" apart from "genuinely never linked",
/// instead of bouncing both into the same "not linked" screen.
@freezed
sealed class Principal with _$Principal {
  /// No session at all.
  const factory Principal.signedOut() = PrincipalSignedOut;

  /// The token's own claims identify a staff principal.
  const factory Principal.staff(AppClaims claims) = PrincipalStaff;

  /// Signed in, no claims yet, but `current_staff()` found a linked staff
  /// row -- the session just needs [AuthController.linkPrincipal] (or any
  /// refresh) to pick up the claims the hook would stamp.
  const factory Principal.staffPendingRefresh(CurrentStaff staff) =
      PrincipalStaffPendingRefresh;

  /// Signed in, no claims, and `current_staff()` found no linked row. The
  /// link screen then tries `link_staff_account()` once: an invited
  /// colleague is adopted, anyone else is signed out as non-staff.
  const factory Principal.notLinked() = PrincipalNotLinked;
}

/// Shown on the login screen after a non-staff account is signed out.
/// Lives outside [principalProvider] because signing out rebuilds that
/// provider, and the sentence has to outlive the session it explains.
@Riverpod(keepAlive: true)
class SignInNotice extends _$SignInNotice {
  @override
  String? build() => null;

  void show(String message) => state = message;

  void clear() => state = null;
}

/// Signs a non-staff account out and leaves [kStaffOnlyMessage] for the
/// login screen. The notice is set even if the sign-out call itself fails:
/// the router still lands on login, and the sentence is still true.
///
/// Takes the notice notifier rather than a [Ref] because the caller's ref
/// may be rebuilt by the sign-out it triggers.
Future<void> turnAwayNonStaff(
  AuthRepository repository,
  SignInNotice notice, {
  String message = kStaffOnlyMessage,
}) async {
  // Step out of the caller's synchronous build first: signing out notifies
  // the session listeners, and Riverpod refuses a provider that modifies
  // another while it is still building.
  await Future<void>.microtask(() {});
  try {
    await repository.signOut();
  } on Exception {
    // Nothing more to do: the account still never reaches a shell.
  }
  notice.show(message);
}

/// Resolves [Principal] for the current session. The router and every
/// screen that needs to know "who is this" read this provider rather than
/// re-deriving it.
@riverpod
Future<Principal> principal(Ref ref) async {
  final session = ref.watch(sessionProvider);
  if (session == null) {
    return const Principal.signedOut();
  }

  final repository = ref.watch(authRepositoryProvider);
  final notice = ref.read(signInNoticeProvider.notifier);

  final claims = ref.watch(claimsProvider);
  if (claims != null) {
    if (claims.isStaff) {
      return Principal.staff(claims);
    }
    await turnAwayNonStaff(repository, notice);
    return const Principal.signedOut();
  }

  final staff = await repository.currentStaff();
  if (staff == null) {
    return const Principal.notLinked();
  }

  // A staff row exists but the token predates it, so it carries no claims
  // and every RLS-scoped read would come back empty. Refresh once, here,
  // rather than routing into a shell that looks fine and silently sees
  // nothing. One attempt only: if the refreshed token still has no claims
  // (the access-token hook disabled, say), the pending state renders and
  // says so instead of spinning.
  Session? refreshedSession;
  try {
    refreshedSession = await repository.refreshSession();
  } on Exception {
    // A refresh that fails leaves the stale token in place; the pending state
    // below is still the honest answer.
    refreshedSession = null;
  }

  final refreshedClaims = refreshedSession == null
      ? null
      : AppClaims.fromSession(refreshedSession);

  if (refreshedClaims == null) {
    return Principal.staffPendingRefresh(staff);
  }
  if (!refreshedClaims.isStaff) {
    await turnAwayNonStaff(repository, notice);
    return const Principal.signedOut();
  }
  return Principal.staff(refreshedClaims);
}

/// The outcome of the most recent [AuthController.linkPrincipal] attempt.
///
/// `notLinked` is a normal, renderable state -- no staff row for this email
/// (the account has already been signed out by then), or an invitation at
/// two gyms the owner needs to resolve -- not an error. Only an
/// unexpected failure (network, an unrecognised Postgres error) surfaces
/// through [AsyncValue.error].
@freezed
sealed class LinkOutcome with _$LinkOutcome {
  const factory LinkOutcome.linked(String principalId) = LinkOutcomeLinked;
  const factory LinkOutcome.notLinked(LinkFailure reason) =
      LinkOutcomeNotLinked;
}

/// Sign-in, sign-out, and account-linking, as one `AsyncValue<LinkOutcome?>`
/// state: `null` before anything has been attempted, `loading` mid-call,
/// `data(LinkOutcome...)` after a [linkPrincipal] attempt settles, and
/// `error` only for a failure none of the above accounts for.
@riverpod
class AuthController extends _$AuthController {
  @override
  FutureOr<LinkOutcome?> build() => null;

  /// Signs in with email + password. Loading and failure both surface
  /// through [AsyncValue] -- widgets read `.isLoading` / `.hasError`
  /// directly rather than this controller exposing bespoke flags.
  Future<void> signIn({required String email, required String password}) async {
    ref.read(signInNoticeProvider.notifier).clear();
    state = const AsyncValue.loading();
    final result = await AsyncValue.guard<LinkOutcome?>(() async {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: email, password: password);
      return null;
    });
    // A different person signing in replaces the whole provider scope
    // (`account_scope.dart`), this controller with it.
    if (ref.mounted) state = result;
  }

  /// Signs out and re-resolves who is signed in. What the account's screens
  /// cached is dropped by `AccountScope` when a different person signs in.
  Future<void> signOut() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signOut();
      ref.invalidate(sessionProvider);
      ref.invalidate(claimsProvider);
      ref.invalidate(principalProvider);
      return null;
    });
  }

  /// Adopts the staff invitation for the signed-in account, refreshes the
  /// session so the new claims are picked up, then invalidates the
  /// session/claims/principal providers so the router re-evaluates.
  ///
  /// A [LinkFailure] is not surfaced as an error state: it becomes
  /// `LinkOutcome.notLinked`, a value the UI renders directly. When there is
  /// no staff row at all, or the linked row is not active (no staff claims
  /// after the refresh and `current_staff()` finds nothing), the account
  /// cannot use the app, so it is also signed out -- with [kStaffOnlyMessage]
  /// for no staff row, [kInactiveStaffMessage] for an inactive one -- and the
  /// outcome is `notLinked(noInvitation)`.
  Future<void> linkPrincipal() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(authRepositoryProvider);
      try {
        final principalId = await repository.linkStaffAccount();
        final refreshed = await repository.refreshSession();
        final claims = refreshed == null
            ? null
            : AppClaims.fromSession(refreshed);
        // `link_staff_account()` hands back the id of an already-linked row
        // whatever its status, but `current_staff()` and the token hook only
        // recognise an *active* one. A deactivated colleague would otherwise
        // sit on /link behind "Taking you in..." forever: linked, yet never
        // a staff principal. If neither the new token nor `current_staff()`
        // says staff, this account cannot use the app -- sign it out.
        if (claims?.isStaff != true &&
            await repository.currentStaff() == null) {
          await _turnAway(repository, message: kInactiveStaffMessage);
          return const LinkOutcome.notLinked(LinkFailure.noInvitation);
        }
        ref.invalidate(sessionProvider);
        ref.invalidate(claimsProvider);
        ref.invalidate(principalProvider);
        return LinkOutcome.linked(principalId);
      } on LinkException catch (exception) {
        if (exception.failure == LinkFailure.noInvitation) {
          await _turnAway(repository);
        }
        return LinkOutcome.notLinked(exception.failure);
      }
    });
  }

  /// Signs an account that cannot use the app out with [message] (by
  /// default [kStaffOnlyMessage]) and drops every provider scoped to its
  /// session.
  Future<void> _turnAway(
    AuthRepository repository, {
    String message = kStaffOnlyMessage,
  }) async {
    await turnAwayNonStaff(
      repository,
      ref.read(signInNoticeProvider.notifier),
      message: message,
    );
    ref.invalidate(sessionProvider);
    ref.invalidate(claimsProvider);
    ref.invalidate(principalProvider);
  }
}
