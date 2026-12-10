// A repository is the only thing that touches `supabase` (PLANNING.md §6).
// Controllers call repositories; widgets call controllers.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/supabase/auth_deep_links.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'auth_repository.g.dart';

/// Why [AuthRepository.linkStaffAccount] did not adopt an invitation.
///
/// `noInvitation` is the normal outcome for an account with no staff row
/// behind it -- a member who installed the wrong app, say -- and callers sign
/// that account out rather than treat it as an unexpected error.
enum LinkFailure {
  /// `link_staff_account()` raised `no_data_found`: no unlinked staff row
  /// matches the signed-in account's email.
  noInvitation,

  /// `link_staff_account()` raised `too_many_rows`: the same email is invited
  /// at more than one gym, and its single-row update cannot pick one.
  ambiguousInvitation,

  /// `link_staff_account()` raised `insufficient_privilege`: there is no
  /// signed-in user (`auth.uid()` was null).
  notAuthenticated,

  /// Any other failure -- a genuine, unexpected error.
  unknown,
}

/// Thrown by [AuthRepository.linkStaffAccount] when the RPC does not adopt
/// an invitation. Carries a [LinkFailure] so callers can branch on why.
class LinkException implements Exception {
  const LinkException(this.failure, [this.message]);

  final LinkFailure failure;
  final String? message;

  @override
  String toString() =>
      'LinkException(${failure.name}'
      '${message != null ? ': $message' : ''})';
}

/// Postgres condition names `link_staff_account()` raises, and their fixed
/// SQLSTATE codes (Postgres Appendix A) -- not something a database upgrade
/// changes.
const _noDataFoundSqlstate = 'P0002';
const _tooManyRowsSqlstate = 'P0003';
const _insufficientPrivilegeSqlstate = '42501';

/// Maps a [PostgrestException] raised by `link_staff_account()` to the
/// [LinkFailure] it represents. Exposed as a pure function so it can be unit
/// tested without a real Supabase client.
LinkFailure mapLinkFailure(PostgrestException exception) {
  switch (exception.code) {
    case _noDataFoundSqlstate:
      return LinkFailure.noInvitation;
    case _tooManyRowsSqlstate:
      return LinkFailure.ambiguousInvitation;
    case _insufficientPrivilegeSqlstate:
      return LinkFailure.notAuthenticated;
    default:
      return LinkFailure.unknown;
  }
}

/// The auth data layer: sign-in/out, linking a staff invitation, and reading
/// the staff principal row. Gym Tross is staff-only; members use the LOG
/// Fitness app. See PLANNING.md §5 ("Claims contract") and
/// `../logfitness_saas/supabase/migrations/20260927120000_staff_account_can_be_linked_by_a_manager.sql`.
class AuthRepository {
  const AuthRepository(this._client);

  final SupabaseClient _client;

  /// Signs in with email + password -- the same account the staff member
  /// uses on the web console.
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Forces a token refresh so a session picks up claims stamped by the
  /// access-token hook after linking. Returns the refreshed session, or
  /// `null` if there was none to refresh.
  Future<Session?> refreshSession() async {
    final response = await _client.auth.refreshSession();
    return response.session;
  }

  /// Adopts the staff invitation for the signed-in account's email, exactly
  /// as the console's `app/auth/link/route.ts` does. Idempotent: an
  /// already-linked account gets its own staff id back.
  ///
  /// Throws [LinkException] when the RPC raises `no_data_found` (no staff
  /// row for this email), `too_many_rows` (invited at two gyms), or
  /// `insufficient_privilege` (no signed-in user) -- and wraps anything else
  /// as [LinkFailure.unknown].
  Future<String> linkStaffAccount() async {
    try {
      final result = await _client.rpc('link_staff_account');
      return result as String;
    } on PostgrestException catch (exception) {
      throw LinkException(mapLinkFailure(exception), exception.message);
    }
  }

  /// Sends the password-reset email. The link comes back to the app through
  /// the custom scheme in `lib/supabase/auth_deep_links.dart`, so the redirect
  /// is not the caller's to choose.
  Future<void> sendPasswordReset(String email) {
    return _client.auth.resetPasswordForEmail(
      email,
      redirectTo: kAuthRedirectUrl,
    );
  }

  /// Sets a new password on the signed-in account. The emailed reset link
  /// hands supabase_flutter a session, and the password is what makes the
  /// account usable afterwards.
  Future<UserResponse> updatePassword(String password) {
    return _client.auth.updateUser(UserAttributes(password: password));
  }

  /// The staff-principal row for the signed-in account, or `null` when
  /// there is none. Read via RPC rather than the `staff` table because it is
  /// readable before the session carries claims, which is the whole point.
  Future<CurrentStaff?> currentStaff() async {
    final rows = await _client.rpc('current_staff') as List<dynamic>;
    if (rows.isEmpty) {
      return null;
    }
    return CurrentStaff.fromJson(rows.first as Map<String, dynamic>);
  }
}

@riverpod
AuthRepository authRepository(Ref ref) {
  return AuthRepository(ref.watch(supabaseClientProvider));
}
