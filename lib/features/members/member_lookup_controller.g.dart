// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_lookup_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(MemberLookup)
final memberLookupProvider = MemberLookupProvider._();

final class MemberLookupProvider
    extends $AsyncNotifierProvider<MemberLookup, List<Member>> {
  MemberLookupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberLookupProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberLookupHash();

  @$internal
  @override
  MemberLookup create() => MemberLookup();
}

String _$memberLookupHash() => r'a09f806d782515a7d3ff06537b833c7f986f5614';

abstract class _$MemberLookup extends $AsyncNotifier<List<Member>> {
  FutureOr<List<Member>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<Member>>, List<Member>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Member>>, List<Member>>,
              AsyncValue<List<Member>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
