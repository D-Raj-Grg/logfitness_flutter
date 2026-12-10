// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'phone_actions_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(PhoneActions)
final phoneActionsProvider = PhoneActionsProvider._();

final class PhoneActionsProvider extends $NotifierProvider<PhoneActions, bool> {
  PhoneActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneActionsHash();

  @$internal
  @override
  PhoneActions create() => PhoneActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$phoneActionsHash() => r'c2ca9cf94226b01f0febf997ed8d7692934b9c9f';

abstract class _$PhoneActions extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
