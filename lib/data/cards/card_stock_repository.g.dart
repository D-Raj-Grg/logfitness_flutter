// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_stock_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(cardStockRepository)
final cardStockRepositoryProvider = CardStockRepositoryProvider._();

final class CardStockRepositoryProvider
    extends
        $FunctionalProvider<
          CardStockRepository,
          CardStockRepository,
          CardStockRepository
        >
    with $Provider<CardStockRepository> {
  CardStockRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cardStockRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cardStockRepositoryHash();

  @$internal
  @override
  $ProviderElement<CardStockRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CardStockRepository create(Ref ref) {
    return cardStockRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CardStockRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CardStockRepository>(value),
    );
  }
}

String _$cardStockRepositoryHash() =>
    r'd5dc59e23cb542898367da13e64c3b932a5bb7f8';
