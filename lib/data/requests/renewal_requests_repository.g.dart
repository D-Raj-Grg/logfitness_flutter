// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'renewal_requests_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(renewalRequestsRepository)
final renewalRequestsRepositoryProvider = RenewalRequestsRepositoryProvider._();

final class RenewalRequestsRepositoryProvider
    extends
        $FunctionalProvider<
          RenewalRequestsRepository,
          RenewalRequestsRepository,
          RenewalRequestsRepository
        >
    with $Provider<RenewalRequestsRepository> {
  RenewalRequestsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'renewalRequestsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$renewalRequestsRepositoryHash();

  @$internal
  @override
  $ProviderElement<RenewalRequestsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RenewalRequestsRepository create(Ref ref) {
    return renewalRequestsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RenewalRequestsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RenewalRequestsRepository>(value),
    );
  }
}

String _$renewalRequestsRepositoryHash() =>
    r'2d26593e2edcc079d29f006560a4b6cb428f34bd';
