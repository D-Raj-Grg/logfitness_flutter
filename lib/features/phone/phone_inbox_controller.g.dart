// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'phone_inbox_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What the conversation list is searched for -- a name or part of a number.
/// Empty is no search.
///
/// Auto-disposed, so it lives exactly as long as something watches it. The
/// inbox screen watches it for its whole life (see `PhoneInboxScreen.build`),
/// not just while the Messages tab is selected: the search box belongs to the
/// screen and survives a switch to Calls, so the search it holds must too, or
/// the box says "anjali" over a list that is no longer filtered.

@ProviderFor(PhoneSearch)
final phoneSearchProvider = PhoneSearchProvider._();

/// What the conversation list is searched for -- a name or part of a number.
/// Empty is no search.
///
/// Auto-disposed, so it lives exactly as long as something watches it. The
/// inbox screen watches it for its whole life (see `PhoneInboxScreen.build`),
/// not just while the Messages tab is selected: the search box belongs to the
/// screen and survives a switch to Calls, so the search it holds must too, or
/// the box says "anjali" over a list that is no longer filtered.
final class PhoneSearchProvider extends $NotifierProvider<PhoneSearch, String> {
  /// What the conversation list is searched for -- a name or part of a number.
  /// Empty is no search.
  ///
  /// Auto-disposed, so it lives exactly as long as something watches it. The
  /// inbox screen watches it for its whole life (see `PhoneInboxScreen.build`),
  /// not just while the Messages tab is selected: the search box belongs to the
  /// screen and survives a switch to Calls, so the search it holds must too, or
  /// the box says "anjali" over a list that is no longer filtered.
  PhoneSearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneSearchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneSearchHash();

  @$internal
  @override
  PhoneSearch create() => PhoneSearch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$phoneSearchHash() => r'ae934e81c19d05fb0370768757b6e8b3978d7f16';

/// What the conversation list is searched for -- a name or part of a number.
/// Empty is no search.
///
/// Auto-disposed, so it lives exactly as long as something watches it. The
/// inbox screen watches it for its whole life (see `PhoneInboxScreen.build`),
/// not just while the Messages tab is selected: the search box belongs to the
/// screen and survives a switch to Calls, so the search it holds must too, or
/// the box says "anjali" over a list that is no longer filtered.

abstract class _$PhoneSearch extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(PhoneConversations)
final phoneConversationsProvider = PhoneConversationsProvider._();

final class PhoneConversationsProvider
    extends
        $AsyncNotifierProvider<PhoneConversations, List<PhoneConversation>> {
  PhoneConversationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneConversationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneConversationsHash();

  @$internal
  @override
  PhoneConversations create() => PhoneConversations();
}

String _$phoneConversationsHash() =>
    r'4d0513a39ad4f28dff26efe56d3870bdd857376a';

abstract class _$PhoneConversations
    extends $AsyncNotifier<List<PhoneConversation>> {
  FutureOr<List<PhoneConversation>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<List<PhoneConversation>>,
              List<PhoneConversation>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<PhoneConversation>>,
                List<PhoneConversation>
              >,
              AsyncValue<List<PhoneConversation>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(PhoneCalls)
final phoneCallsProvider = PhoneCallsProvider._();

final class PhoneCallsProvider
    extends $AsyncNotifierProvider<PhoneCalls, PhoneCallsState> {
  PhoneCallsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneCallsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneCallsHash();

  @$internal
  @override
  PhoneCalls create() => PhoneCalls();
}

String _$phoneCallsHash() => r'9c0b6fcb92f2a9248d8e53c7939e1610c74fc022';

abstract class _$PhoneCalls extends $AsyncNotifier<PhoneCallsState> {
  FutureOr<PhoneCallsState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PhoneCallsState>, PhoneCallsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PhoneCallsState>, PhoneCallsState>,
              AsyncValue<PhoneCallsState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(PhoneOptOuts)
final phoneOptOutsProvider = PhoneOptOutsProvider._();

final class PhoneOptOutsProvider
    extends $AsyncNotifierProvider<PhoneOptOuts, List<SmsOptOut>> {
  PhoneOptOutsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneOptOutsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneOptOutsHash();

  @$internal
  @override
  PhoneOptOuts create() => PhoneOptOuts();
}

String _$phoneOptOutsHash() => r'3b6f667f90bc84a4adda59305342dd7f396c9307';

abstract class _$PhoneOptOuts extends $AsyncNotifier<List<SmsOptOut>> {
  FutureOr<List<SmsOptOut>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<SmsOptOut>>, List<SmsOptOut>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<SmsOptOut>>, List<SmsOptOut>>,
              AsyncValue<List<SmsOptOut>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
