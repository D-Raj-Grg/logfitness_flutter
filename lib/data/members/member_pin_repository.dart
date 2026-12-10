// A member's app PIN, from the desk. One-for-one with the console's
// `lib/db/member-pin.ts`: `member_pin_status`, `set_member_pin` and
// `clear_member_pin`, all security definer behind `member_pin_authorize`
// (front desk and up, the member's home branch unless owner).
//
// PIN HYGIENE: a generated PIN is returned to the caller and nowhere else.
// Nothing here logs, caches or wraps it in a model with a `toString`; a
// custom PIN is passed straight through. The caller must not log the result
// either.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/members/member_pin.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'member_pin_repository.g.dart';

class MemberPinRepository {
  const MemberPinRepository(this._client);

  final SupabaseClient _client;

  Future<MemberPinStatus> getMemberPinStatus(String memberId) {
    return guardFailures(() async {
      final dynamic raw = await _client.rpc<dynamic>(
        'member_pin_status',
        params: <String, dynamic>{'p_member_id': memberId},
      );
      if (raw is! Map) return const MemberPinStatus();
      return MemberPinStatus.fromJson(Map<String, dynamic>.from(raw));
    });
  }

  /// Sets the member's PIN and clears any lock. With no [pin] the database
  /// generates six digits and they are returned -- once, never stored. With
  /// one it must be exactly 6 digits or the RPC raises "A PIN is exactly 6
  /// digits"; the return is then null.
  Future<String?> setMemberPin({required String memberId, String? pin}) {
    return guardFailures(() async {
      final dynamic raw = await _client.rpc<dynamic>(
        'set_member_pin',
        params: rpcParams(<String, dynamic>{
          'p_member_id': memberId,
          'p_pin': (pin == null || pin.isEmpty) ? null : pin,
        }),
      );
      return raw is Map ? raw['pin'] as String? : null;
    });
  }

  /// Removes the PIN. Returns whether there was one.
  Future<bool> clearMemberPin(String memberId) {
    return guardFailures(() async {
      final dynamic raw = await _client.rpc<dynamic>(
        'clear_member_pin',
        params: <String, dynamic>{'p_member_id': memberId},
      );
      return raw is Map && raw['had_pin'] == true;
    });
  }
}

@riverpod
MemberPinRepository memberPinRepository(Ref ref) {
  return MemberPinRepository(ref.watch(supabaseClientProvider));
}
