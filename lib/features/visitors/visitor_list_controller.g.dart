// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'visitor_list_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The filter the log is currently showing.
///
/// Defaults to the callbacks the desk still owes -- `open` is
/// `new` + `contacted`, matching the `visitors_open_idx` partial index
/// upstream. A log opens on the work, not on the archive.

@ProviderFor(VisitorFilter)
final visitorFilterProvider = VisitorFilterProvider._();

/// The filter the log is currently showing.
///
/// Defaults to the callbacks the desk still owes -- `open` is
/// `new` + `contacted`, matching the `visitors_open_idx` partial index
/// upstream. A log opens on the work, not on the archive.
final class VisitorFilterProvider
    extends $NotifierProvider<VisitorFilter, VisitorListFilter> {
  /// The filter the log is currently showing.
  ///
  /// Defaults to the callbacks the desk still owes -- `open` is
  /// `new` + `contacted`, matching the `visitors_open_idx` partial index
  /// upstream. A log opens on the work, not on the archive.
  VisitorFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'visitorFilterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$visitorFilterHash();

  @$internal
  @override
  VisitorFilter create() => VisitorFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VisitorListFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VisitorListFilter>(value),
    );
  }
}

String _$visitorFilterHash() => r'cc81ed2a5c6c8f69c1904855ebf3780bf9bd7a36';

/// The filter the log is currently showing.
///
/// Defaults to the callbacks the desk still owes -- `open` is
/// `new` + `contacted`, matching the `visitors_open_idx` partial index
/// upstream. A log opens on the work, not on the archive.

abstract class _$VisitorFilter extends $Notifier<VisitorListFilter> {
  VisitorListFilter build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<VisitorListFilter, VisitorListFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VisitorListFilter, VisitorListFilter>,
              VisitorListFilter,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(VisitorList)
final visitorListProvider = VisitorListProvider._();

final class VisitorListProvider
    extends $AsyncNotifierProvider<VisitorList, VisitorListState> {
  VisitorListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'visitorListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$visitorListHash();

  @$internal
  @override
  VisitorList create() => VisitorList();
}

String _$visitorListHash() => r'56e15d9f38f5be51fc35b60386040589a01af675';

abstract class _$VisitorList extends $AsyncNotifier<VisitorListState> {
  FutureOr<VisitorListState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<VisitorListState>, VisitorListState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<VisitorListState>, VisitorListState>,
              AsyncValue<VisitorListState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// How often the log looks for new app bookings while it is open.
///
/// Polling, not realtime: this app uses realtime nowhere, and a booking made in
/// the members' app should reach a desk that already has the log open. The
/// console's fallback interval. A provider rather than a constant so a test can
/// shrink it.

@ProviderFor(visitorPollInterval)
final visitorPollIntervalProvider = VisitorPollIntervalProvider._();

/// How often the log looks for new app bookings while it is open.
///
/// Polling, not realtime: this app uses realtime nowhere, and a booking made in
/// the members' app should reach a desk that already has the log open. The
/// console's fallback interval. A provider rather than a constant so a test can
/// shrink it.

final class VisitorPollIntervalProvider
    extends $FunctionalProvider<Duration, Duration, Duration>
    with $Provider<Duration> {
  /// How often the log looks for new app bookings while it is open.
  ///
  /// Polling, not realtime: this app uses realtime nowhere, and a booking made in
  /// the members' app should reach a desk that already has the log open. The
  /// console's fallback interval. A provider rather than a constant so a test can
  /// shrink it.
  VisitorPollIntervalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'visitorPollIntervalProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$visitorPollIntervalHash();

  @$internal
  @override
  $ProviderElement<Duration> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Duration create(Ref ref) {
    return visitorPollInterval(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Duration value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Duration>(value),
    );
  }
}

String _$visitorPollIntervalHash() =>
    r'951007449b90f0c6696cbe8f1c8ba24a0b797a18';

/// How many app bookings nobody has acted on yet -- `source = 'app'` and
/// `status = 'new'` -- for the Visitors badge. Mirrors `countNewAppBookings` in
/// the console.
///
/// Scoped by the shell's branch selection, so the number agrees with the list
/// it points at. Auto-disposed and re-read when the scope changes; anything
/// that writes a visitor invalidates it (`VisitorActions`), because arriving,
/// following up and marking not-joining all take a booking out of `new`.
///
/// Shown on the "From app" entry of the log's filter menu. The side menu's per-
/// destination badge hook reads this same provider when it lands.

@ProviderFor(newAppBookingsCount)
final newAppBookingsCountProvider = NewAppBookingsCountProvider._();

/// How many app bookings nobody has acted on yet -- `source = 'app'` and
/// `status = 'new'` -- for the Visitors badge. Mirrors `countNewAppBookings` in
/// the console.
///
/// Scoped by the shell's branch selection, so the number agrees with the list
/// it points at. Auto-disposed and re-read when the scope changes; anything
/// that writes a visitor invalidates it (`VisitorActions`), because arriving,
/// following up and marking not-joining all take a booking out of `new`.
///
/// Shown on the "From app" entry of the log's filter menu. The side menu's per-
/// destination badge hook reads this same provider when it lands.

final class NewAppBookingsCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// How many app bookings nobody has acted on yet -- `source = 'app'` and
  /// `status = 'new'` -- for the Visitors badge. Mirrors `countNewAppBookings` in
  /// the console.
  ///
  /// Scoped by the shell's branch selection, so the number agrees with the list
  /// it points at. Auto-disposed and re-read when the scope changes; anything
  /// that writes a visitor invalidates it (`VisitorActions`), because arriving,
  /// following up and marking not-joining all take a booking out of `new`.
  ///
  /// Shown on the "From app" entry of the log's filter menu. The side menu's per-
  /// destination badge hook reads this same provider when it lands.
  NewAppBookingsCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'newAppBookingsCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$newAppBookingsCountHash();

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    return newAppBookingsCount(ref);
  }
}

String _$newAppBookingsCountHash() =>
    r'85a9b165aad6c4a2acb865e4bde58fba4a12b13f';
