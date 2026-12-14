// The console's `rpcErrorMessage` for this app: an RPC's refusal shown in the
// database's own words.
//
// Shared by the request answers and the member PIN sheet (and anything else
// whose RPCs raise `insufficient_privilege` with a sentence written for the
// desk), so the two features do not import each other for it.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/domain/errors/app_failure.dart';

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
