// The door readers: the list and the five writes behind Settings -> Devices.
//
// Mirrors `lib/db/devices.ts` (and `setDeviceSmsModem` in `lib/db/sms-modem.ts`)
// in `logfitness_saas`. `devices` has no client write policy; every change is
// one of these RPCs, which check the role and branch reach themselves.
//
// DEVICE KEYS. Three of the calls answer with a reader's plaintext key, once.
// It is returned to the caller and kept nowhere here: not in a field, a
// provider, a log, or the `cause` of a failure.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/devices/device.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// A reply without the key it exists to carry. No `cause`: whatever did come
/// back is not worth keeping next to a secret.
const AppFailure _noKey = AppFailure(
  FailureKind.unknown,
  'The server did not send the key.',
);

class DevicesRepository {
  const DevicesRepository(this._client);

  final SupabaseClient _client;

  /// Readers by name. [branchIds] null is every branch (an owner); otherwise
  /// only those, which is what the write RPCs will accept from a manager.
  Future<List<Device>> listDevices({Set<String>? branchIds}) {
    return guardFailures(() async {
      var request = _client.from('devices').select(Device.columns);
      if (branchIds != null) {
        request = request.inFilter('branch_id', branchIds.toList());
      }
      // postgrest-dart's `order` defaults to descending.
      final List<Map<String, dynamic>> rows = await request.order(
        'name',
        ascending: true,
      );
      return rows.map(Device.fromRow).toList(growable: false);
    });
  }

  /// `register_device`: the new reader's name and its key.
  Future<({String name, String key})> registerDevice({
    required String branchId,
    required String name,
  }) {
    return guardFailures(() async {
      final Object? reply = await _client.rpc<Object?>(
        'register_device',
        params: <String, dynamic>{
          'p_branch_id': branchId,
          'p_name': name.trim(),
        },
      );
      final Object? registered = reply is Map ? reply['name'] : null;
      return (
        name: registered is String ? registered : name.trim(),
        key: _requireKey(reply),
      );
    });
  }

  /// `rotate_device_key`: the old key stops working at once.
  Future<String> rotateKey(String deviceId) {
    return guardFailures(() async {
      final Object? reply = await _client.rpc<Object?>(
        'rotate_device_key',
        params: <String, dynamic>{'p_device_id': deviceId},
      );
      return _requireKey(reply);
    });
  }

  /// `update_device`; an argument left out is left as it is.
  Future<void> rename(String deviceId, String name) {
    return guardFailures(() async {
      await _client.rpc<Object?>(
        'update_device',
        params: <String, dynamic>{
          'p_device_id': deviceId,
          'p_name': name.trim(),
        },
      );
    });
  }

  Future<void> setStatus(String deviceId, DeviceStatus status) {
    return guardFailures(() async {
      await _client.rpc<Object?>(
        'update_device',
        params: <String, dynamic>{
          'p_device_id': deviceId,
          'p_status': status.name,
        },
      );
    });
  }

  /// `set_device_sms_modem` (owner only). The key is non-null only when this
  /// call turned the modem on: becoming one replaces the reader's key.
  Future<String?> setSmsModem(String deviceId, {required bool on}) {
    return guardFailures(() async {
      final Object? reply = await _client.rpc<Object?>(
        'set_device_sms_modem',
        params: <String, dynamic>{'p_device_id': deviceId, 'p_on': on},
      );
      final Object? key = reply is Map ? reply['key'] : null;
      return on && key is String && key.isNotEmpty ? key : null;
    });
  }

  static String _requireKey(Object? reply) {
    final Object? key = reply is Map ? reply['key'] : null;
    if (key is String && key.isNotEmpty) return key;
    throw _noKey;
  }
}

final Provider<DevicesRepository> devicesRepositoryProvider =
    Provider<DevicesRepository>(
      (Ref ref) => DevicesRepository(ref.watch(supabaseClientProvider)),
    );
