// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staff_attendance_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(staffAttendanceRepository)
final staffAttendanceRepositoryProvider = StaffAttendanceRepositoryProvider._();

final class StaffAttendanceRepositoryProvider
    extends
        $FunctionalProvider<
          StaffAttendanceRepository,
          StaffAttendanceRepository,
          StaffAttendanceRepository
        >
    with $Provider<StaffAttendanceRepository> {
  StaffAttendanceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'staffAttendanceRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$staffAttendanceRepositoryHash();

  @$internal
  @override
  $ProviderElement<StaffAttendanceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StaffAttendanceRepository create(Ref ref) {
    return staffAttendanceRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StaffAttendanceRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StaffAttendanceRepository>(value),
    );
  }
}

String _$staffAttendanceRepositoryHash() =>
    r'85448041cc43e6d9279026eda84bce4384390cbb';
