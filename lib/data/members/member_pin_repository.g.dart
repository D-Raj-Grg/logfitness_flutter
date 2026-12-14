// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_pin_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(memberPinRepository)
final memberPinRepositoryProvider = MemberPinRepositoryProvider._();

final class MemberPinRepositoryProvider
    extends
        $FunctionalProvider<
          MemberPinRepository,
          MemberPinRepository,
          MemberPinRepository
        >
    with $Provider<MemberPinRepository> {
  MemberPinRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberPinRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberPinRepositoryHash();

  @$internal
  @override
  $ProviderElement<MemberPinRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MemberPinRepository create(Ref ref) {
    return memberPinRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberPinRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberPinRepository>(value),
    );
  }
}

String _$memberPinRepositoryHash() =>
    r'e308c8422d66e529f4b4eaa3cf50079c45a0bc9c';
