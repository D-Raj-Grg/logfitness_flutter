// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'phone_unread_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(phoneUnread)
final phoneUnreadProvider = PhoneUnreadProvider._();

final class PhoneUnreadProvider
    extends
        $FunctionalProvider<
          AsyncValue<PhoneUnreadCounts>,
          PhoneUnreadCounts,
          FutureOr<PhoneUnreadCounts>
        >
    with
        $FutureModifier<PhoneUnreadCounts>,
        $FutureProvider<PhoneUnreadCounts> {
  PhoneUnreadProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneUnreadProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneUnreadHash();

  @$internal
  @override
  $FutureProviderElement<PhoneUnreadCounts> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PhoneUnreadCounts> create(Ref ref) {
    return phoneUnread(ref);
  }
}

String _$phoneUnreadHash() => r'41df6780281f870dda875963439d862979971ca4';
