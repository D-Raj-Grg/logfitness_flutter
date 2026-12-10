// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'orgs_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(orgsRepository)
final orgsRepositoryProvider = OrgsRepositoryProvider._();

final class OrgsRepositoryProvider
    extends $FunctionalProvider<OrgsRepository, OrgsRepository, OrgsRepository>
    with $Provider<OrgsRepository> {
  OrgsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'orgsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$orgsRepositoryHash();

  @$internal
  @override
  $ProviderElement<OrgsRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OrgsRepository create(Ref ref) {
    return orgsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OrgsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OrgsRepository>(value),
    );
  }
}

String _$orgsRepositoryHash() => r'f450a5dc23172fb1d0b831dc96f15942ebbba7d3';

/// Whether this gym records check-out, loaded once and shared by every
/// attendance surface.
///
/// Resolves to off for a session with no org claim -- there is nothing to read,
/// and off is what an unset key means. The Preferences save invalidates it, so
/// a switch the owner just flipped is not read from a stale answer.

@ProviderFor(trackCheckOut)
final trackCheckOutProvider = TrackCheckOutProvider._();

/// Whether this gym records check-out, loaded once and shared by every
/// attendance surface.
///
/// Resolves to off for a session with no org claim -- there is nothing to read,
/// and off is what an unset key means. The Preferences save invalidates it, so
/// a switch the owner just flipped is not read from a stale answer.

final class TrackCheckOutProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Whether this gym records check-out, loaded once and shared by every
  /// attendance surface.
  ///
  /// Resolves to off for a session with no org claim -- there is nothing to read,
  /// and off is what an unset key means. The Preferences save invalidates it, so
  /// a switch the owner just flipped is not read from a stale answer.
  TrackCheckOutProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackCheckOutProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackCheckOutHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return trackCheckOut(ref);
  }
}

String _$trackCheckOutHash() => r'31a254a7150ce6fee859181647baf52844fcccdc';
