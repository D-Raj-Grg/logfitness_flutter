// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staff_cards_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(staffCardsRepository)
final staffCardsRepositoryProvider = StaffCardsRepositoryProvider._();

final class StaffCardsRepositoryProvider
    extends
        $FunctionalProvider<
          StaffCardsRepository,
          StaffCardsRepository,
          StaffCardsRepository
        >
    with $Provider<StaffCardsRepository> {
  StaffCardsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'staffCardsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$staffCardsRepositoryHash();

  @$internal
  @override
  $ProviderElement<StaffCardsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StaffCardsRepository create(Ref ref) {
    return staffCardsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StaffCardsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StaffCardsRepository>(value),
    );
  }
}

String _$staffCardsRepositoryHash() =>
    r'6293ec7bfcc07ce93acd4bb6b9648f87f10a72e5';
