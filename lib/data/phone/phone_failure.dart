// How a failed Phone RPC becomes the sentence the desk reads.
//
// `mapError` turns every Postgres `42501` into one generic line ("The database
// refused that. It is outside the branches or the role you are assigned to.").
// That is right for a table policy, where the database's own words are
// "permission denied for table ..." and mean nothing to a person. It is wrong
// for these RPCs, which raise their refusals with a sentence written for the
// desk and which the console shows verbatim:
//
//   phone_staff_org()    "Only the owner or a manager can use the phone"
//   phone_set_opt_out    "Only the owner can change who gets offers"
//
// so the Phone feature keeps that sentence, still marked as a refusal. This is
// the same rule the requests feature applies to its RPCs (`rpcFailure`); it
// lives here, local to Phone, because `app_failure.dart` is shared and its
// behaviour is not this task's to change. When both land, one shared helper
// should replace the two.
//
// Used for the RPC calls only. A table read (`sim_calls`, `sms_opt_outs`) keeps
// the generic mapping, because there the message is the database's internals.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/domain/errors/app_failure.dart';

/// [mapError], except that a `42501` refusal keeps the RPC's own sentence.
///
/// Takes an already-mapped [AppFailure] too (and returns it unchanged unless it
/// is a refusal that still carries its [PostgrestException]), so a caller that
/// catches what a repository threw can pass it through again harmlessly.
AppFailure phoneFailure(Object error, [StackTrace? stackTrace]) {
  final AppFailure mapped = mapError(error, stackTrace);
  final Object? cause = mapped.cause;
  if (!mapped.isRefusal || cause is! PostgrestException) return mapped;

  final String sentence = cause.message.trim();
  if (sentence.isEmpty || _isInternal(sentence)) return mapped;
  return AppFailure(
    FailureKind.refused,
    sentence,
    cause: cause,
    code: mapped.code,
  );
}

/// Postgres's own wording for a missing grant or a failed row-level policy.
/// It is not a sentence for a person, and the generic line says more.
bool _isInternal(String message) {
  final String lower = message.toLowerCase();
  return lower.startsWith('permission denied') ||
      lower.startsWith('new row violates row-level security');
}

/// [guardFailures] for an RPC: the same map-and-rethrow, through [phoneFailure].
Future<T> guardPhoneRpc<T>(Future<T> Function() body) async {
  try {
    return await body();
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(phoneFailure(error, stackTrace), stackTrace);
  }
}
