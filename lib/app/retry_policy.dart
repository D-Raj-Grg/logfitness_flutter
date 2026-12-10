// What Riverpod does with a provider whose read failed.
//
// Its default retries every `Exception` ten times with a backoff of up to
// 6.4 s, so a refusal the database will give again and again sat behind a
// spinner for about 40 seconds. Only a lost connection is worth trying again
// on its own, and only briefly: after that the screen says so and offers
// "Try again".
import 'package:logfitness_flutter/domain/errors/app_failure.dart';

/// The `ProviderScope.retry` of the app. A provider's own `retry:` still wins.
Duration? appRetry(int retryCount, Object error) {
  // Anything the server answered -- a refusal, a rule, a missing row, an
  // expired session -- and any programming error is not `offline`.
  if (mapError(error).kind != FailureKind.offline) {
    return null;
  }
  return switch (retryCount) {
    0 => const Duration(milliseconds: 400),
    1 => const Duration(milliseconds: 1200),
    _ => null,
  };
}
