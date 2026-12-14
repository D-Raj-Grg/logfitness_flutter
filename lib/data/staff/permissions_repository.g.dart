// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permissions_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(permissionsRepository)
final permissionsRepositoryProvider = PermissionsRepositoryProvider._();

final class PermissionsRepositoryProvider
    extends
        $FunctionalProvider<
          PermissionsRepository,
          PermissionsRepository,
          PermissionsRepository
        >
    with $Provider<PermissionsRepository> {
  PermissionsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionsRepositoryHash();

  @$internal
  @override
  $ProviderElement<PermissionsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PermissionsRepository create(Ref ref) {
    return permissionsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PermissionsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PermissionsRepository>(value),
    );
  }
}

String _$permissionsRepositoryHash() =>
    r'9f94a93f7480b6d48c24ffd6d994bc776b0e17a7';
