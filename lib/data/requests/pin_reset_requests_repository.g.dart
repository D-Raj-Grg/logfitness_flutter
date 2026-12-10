// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pin_reset_requests_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pinResetRequestsRepository)
final pinResetRequestsRepositoryProvider =
    PinResetRequestsRepositoryProvider._();

final class PinResetRequestsRepositoryProvider
    extends
        $FunctionalProvider<
          PinResetRequestsRepository,
          PinResetRequestsRepository,
          PinResetRequestsRepository
        >
    with $Provider<PinResetRequestsRepository> {
  PinResetRequestsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pinResetRequestsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinResetRequestsRepositoryHash();

  @$internal
  @override
  $ProviderElement<PinResetRequestsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PinResetRequestsRepository create(Ref ref) {
    return pinResetRequestsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PinResetRequestsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PinResetRequestsRepository>(value),
    );
  }
}

String _$pinResetRequestsRepositoryHash() =>
    r'2fe4faa68dfd72f9659aa07389cadf76690a7702';
