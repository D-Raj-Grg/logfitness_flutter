// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Shown on the login screen after a non-staff account is signed out.
/// Lives outside [principalProvider] because signing out rebuilds that
/// provider, and the sentence has to outlive the session it explains.

@ProviderFor(SignInNotice)
final signInNoticeProvider = SignInNoticeProvider._();

/// Shown on the login screen after a non-staff account is signed out.
/// Lives outside [principalProvider] because signing out rebuilds that
/// provider, and the sentence has to outlive the session it explains.
final class SignInNoticeProvider
    extends $NotifierProvider<SignInNotice, String?> {
  /// Shown on the login screen after a non-staff account is signed out.
  /// Lives outside [principalProvider] because signing out rebuilds that
  /// provider, and the sentence has to outlive the session it explains.
  SignInNoticeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signInNoticeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signInNoticeHash();

  @$internal
  @override
  SignInNotice create() => SignInNotice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$signInNoticeHash() => r'b954685df3ca20b9f6102bf5ed2faaacd48d8511';

/// Shown on the login screen after a non-staff account is signed out.
/// Lives outside [principalProvider] because signing out rebuilds that
/// provider, and the sentence has to outlive the session it explains.

abstract class _$SignInNotice extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Resolves [Principal] for the current session. The router and every
/// screen that needs to know "who is this" read this provider rather than
/// re-deriving it.

@ProviderFor(principal)
final principalProvider = PrincipalProvider._();

/// Resolves [Principal] for the current session. The router and every
/// screen that needs to know "who is this" read this provider rather than
/// re-deriving it.

final class PrincipalProvider
    extends
        $FunctionalProvider<
          AsyncValue<Principal>,
          Principal,
          FutureOr<Principal>
        >
    with $FutureModifier<Principal>, $FutureProvider<Principal> {
  /// Resolves [Principal] for the current session. The router and every
  /// screen that needs to know "who is this" read this provider rather than
  /// re-deriving it.
  PrincipalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'principalProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$principalHash();

  @$internal
  @override
  $FutureProviderElement<Principal> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Principal> create(Ref ref) {
    return principal(ref);
  }
}

String _$principalHash() => r'766908907164c194253d9199ed60dadf642736f6';

/// Sign-in, sign-out, and account-linking, as one `AsyncValue<LinkOutcome?>`
/// state: `null` before anything has been attempted, `loading` mid-call,
/// `data(LinkOutcome...)` after a [linkPrincipal] attempt settles, and
/// `error` only for a failure none of the above accounts for.

@ProviderFor(AuthController)
final authControllerProvider = AuthControllerProvider._();

/// Sign-in, sign-out, and account-linking, as one `AsyncValue<LinkOutcome?>`
/// state: `null` before anything has been attempted, `loading` mid-call,
/// `data(LinkOutcome...)` after a [linkPrincipal] attempt settles, and
/// `error` only for a failure none of the above accounts for.
final class AuthControllerProvider
    extends $AsyncNotifierProvider<AuthController, LinkOutcome?> {
  /// Sign-in, sign-out, and account-linking, as one `AsyncValue<LinkOutcome?>`
  /// state: `null` before anything has been attempted, `loading` mid-call,
  /// `data(LinkOutcome...)` after a [linkPrincipal] attempt settles, and
  /// `error` only for a failure none of the above accounts for.
  AuthControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authControllerHash();

  @$internal
  @override
  AuthController create() => AuthController();
}

String _$authControllerHash() => r'295d18974cc307819edddcc37c264fcc81765a79';

/// Sign-in, sign-out, and account-linking, as one `AsyncValue<LinkOutcome?>`
/// state: `null` before anything has been attempted, `loading` mid-call,
/// `data(LinkOutcome...)` after a [linkPrincipal] attempt settles, and
/// `error` only for a failure none of the above accounts for.

abstract class _$AuthController extends $AsyncNotifier<LinkOutcome?> {
  FutureOr<LinkOutcome?> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<LinkOutcome?>, LinkOutcome?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<LinkOutcome?>, LinkOutcome?>,
              AsyncValue<LinkOutcome?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
