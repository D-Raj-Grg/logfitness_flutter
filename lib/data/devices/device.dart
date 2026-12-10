// Mirrors `DeviceListRow` and the name rule in `logfitness_saas`
// (`lib/db/devices.ts`, `lib/validation/devices.ts`).
//
// A plain class, not freezed: this build adds no codegen.
import 'package:flutter/foundation.dart';

/// `public.device_status`.
enum DeviceStatus {
  active,
  disabled;

  /// A value this build does not know reads as disabled: a reader is only
  /// called working when the server says exactly that, and an unknown status
  /// must not take the list down.
  static DeviceStatus fromWire(Object? value) =>
      value == 'active' ? DeviceStatus.active : DeviceStatus.disabled;
}

/// One reader, without `key_hash`.
@immutable
class Device {
  const Device({
    required this.id,
    required this.branchId,
    required this.name,
    required this.keyPrefix,
    required this.status,
    required this.createdAt,
    this.lastSeenAt,
    this.smsModem = false,
  });

  factory Device.fromRow(Map<String, dynamic> row) {
    final Object? seen = row['last_seen_at'];
    return Device(
      id: row['id'] as String,
      branchId: row['branch_id'] as String,
      name: (row['name'] as String?) ?? '',
      keyPrefix: (row['key_prefix'] as String?) ?? '',
      status: DeviceStatus.fromWire(row['status']),
      createdAt: DateTime.parse(row['created_at'] as String),
      lastSeenAt: seen is String ? DateTime.tryParse(seen) : null,
      smsModem: row['sms_modem'] == true,
    );
  }

  /// The only columns ever selected. `key_hash` is readable by RLS, so a bare
  /// `select()` on `devices` must never be written.
  static const String columns =
      'id, branch_id, name, key_prefix, status, last_seen_at, created_at, '
      'sms_modem';

  final String id;
  final String branchId;
  final String name;
  final String keyPrefix;
  final DeviceStatus status;
  final DateTime createdAt;
  final DateTime? lastSeenAt;

  /// Carries a SIM: sends SMS as well as answering the door.
  final bool smsModem;

  bool get isActive => status == DeviceStatus.active;
}

const int kDeviceNameMaxLength = 60;

/// Why [value] cannot be a reader's name, or null when it can. 1 to 60
/// characters once trimmed.
String? deviceNameError(String value) {
  final String name = value.trim();
  if (name.isEmpty) return 'Name the reader, e.g. "Front door"';
  if (name.length > kDeviceNameMaxLength) {
    return 'Keep the name to 60 characters';
  }
  return null;
}
