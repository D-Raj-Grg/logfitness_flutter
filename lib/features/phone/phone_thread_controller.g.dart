// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'phone_thread_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(PhoneThreadController)
final phoneThreadControllerProvider = PhoneThreadControllerFamily._();

final class PhoneThreadControllerProvider
    extends $AsyncNotifierProvider<PhoneThreadController, PhoneThread> {
  PhoneThreadControllerProvider._({
    required PhoneThreadControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'phoneThreadControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$phoneThreadControllerHash();

  @override
  String toString() {
    return r'phoneThreadControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PhoneThreadController create() => PhoneThreadController();

  @override
  bool operator ==(Object other) {
    return other is PhoneThreadControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$phoneThreadControllerHash() =>
    r'0bed0923b2dc9df772a78f7caaf28eb91372c4c7';

final class PhoneThreadControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          PhoneThreadController,
          AsyncValue<PhoneThread>,
          PhoneThread,
          FutureOr<PhoneThread>,
          String
        > {
  PhoneThreadControllerFamily._()
    : super(
        retry: null,
        name: r'phoneThreadControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PhoneThreadControllerProvider call(String msisdn) =>
      PhoneThreadControllerProvider._(argument: msisdn, from: this);

  @override
  String toString() => r'phoneThreadControllerProvider';
}

abstract class _$PhoneThreadController extends $AsyncNotifier<PhoneThread> {
  late final _$args = ref.$arg as String;
  String get msisdn => _$args;

  FutureOr<PhoneThread> build(String msisdn);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PhoneThread>, PhoneThread>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PhoneThread>, PhoneThread>,
              AsyncValue<PhoneThread>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
