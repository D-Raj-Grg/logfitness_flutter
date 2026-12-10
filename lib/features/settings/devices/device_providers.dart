// The reader list, what to re-read after a change, and how a failed write is
// worded.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/devices/device.dart';
import 'package:logfitness_flutter/data/devices/devices_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

/// Every reader this person can manage: all of them for an owner, the ones at
/// their own branches otherwise. Never carries a key.
final FutureProvider<List<Device>> devicesProvider =
    FutureProvider.autoDispose<List<Device>>(
      (Ref ref) => ref
          .watch(devicesRepositoryProvider)
          .listDevices(branchIds: ref.watch(writableBranchIdsProvider)),
    );

/// Everything that reads `devices`. Takes the container, not a `ref`: the
/// widget that started a write may be gone by the time it lands.
void refreshDevices(ProviderContainer container) {
  container
    ..invalidate(devicesProvider)
    ..invalidate(smsModemDevicesProvider)
    ..invalidate(smsSendingStatusProvider);
}

/// Whether the write may have happened although no answer says so: the
/// connection dropped, or what came back was not the database's.
bool deviceReplyLost(AppFailure failure) =>
    failure.kind == FailureKind.offline ||
    (failure.kind == FailureKind.unknown &&
        // No SQLSTATE: nothing, or an HTTP status from something in between.
        (failure.code == null || failure.code!.length == 3));

/// The database's own sentence where it wrote one, [fallback] otherwise.
String deviceErrorMessage(AppFailure failure, String fallback) =>
    switch (failure.kind) {
      FailureKind.unknown => fallback,
      // Not `failure.message`, which promises nothing was saved.
      FailureKind.offline => '$fallback Check the connection and try again.',
      _ => failure.message,
    };
