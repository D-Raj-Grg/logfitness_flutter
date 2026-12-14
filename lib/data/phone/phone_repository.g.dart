// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'phone_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(phoneRepository)
final phoneRepositoryProvider = PhoneRepositoryProvider._();

final class PhoneRepositoryProvider
    extends
        $FunctionalProvider<PhoneRepository, PhoneRepository, PhoneRepository>
    with $Provider<PhoneRepository> {
  PhoneRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneRepositoryHash();

  @$internal
  @override
  $ProviderElement<PhoneRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PhoneRepository create(Ref ref) {
    return phoneRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhoneRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhoneRepository>(value),
    );
  }
}

String _$phoneRepositoryHash() => r'd5e58e4b884c03bf502a8038a50e3fd65fb2aaa7';
