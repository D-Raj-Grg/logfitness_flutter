// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staff_roles_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(staffRolesRepository)
final staffRolesRepositoryProvider = StaffRolesRepositoryProvider._();

final class StaffRolesRepositoryProvider
    extends
        $FunctionalProvider<
          StaffRolesRepository,
          StaffRolesRepository,
          StaffRolesRepository
        >
    with $Provider<StaffRolesRepository> {
  StaffRolesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'staffRolesRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$staffRolesRepositoryHash();

  @$internal
  @override
  $ProviderElement<StaffRolesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StaffRolesRepository create(Ref ref) {
    return staffRolesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StaffRolesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StaffRolesRepository>(value),
    );
  }
}

String _$staffRolesRepositoryHash() =>
    r'f5df6acd5d6c95c1212c71361ffaa86cb55d406e';
