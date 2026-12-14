// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'phone_recipients_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(phoneRecipientSearch)
final phoneRecipientSearchProvider = PhoneRecipientSearchFamily._();

final class PhoneRecipientSearchProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MemberOverview>>,
          List<MemberOverview>,
          FutureOr<List<MemberOverview>>
        >
    with
        $FutureModifier<List<MemberOverview>>,
        $FutureProvider<List<MemberOverview>> {
  PhoneRecipientSearchProvider._({
    required PhoneRecipientSearchFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'phoneRecipientSearchProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$phoneRecipientSearchHash();

  @override
  String toString() {
    return r'phoneRecipientSearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<MemberOverview>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MemberOverview>> create(Ref ref) {
    final argument = this.argument as String;
    return phoneRecipientSearch(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PhoneRecipientSearchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$phoneRecipientSearchHash() =>
    r'ca74b1085da898b526360bb5dc39a18390a87bec';

final class PhoneRecipientSearchFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<MemberOverview>>, String> {
  PhoneRecipientSearchFamily._()
    : super(
        retry: null,
        name: r'phoneRecipientSearchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PhoneRecipientSearchProvider call(String term) =>
      PhoneRecipientSearchProvider._(argument: term, from: this);

  @override
  String toString() => r'phoneRecipientSearchProvider';
}
