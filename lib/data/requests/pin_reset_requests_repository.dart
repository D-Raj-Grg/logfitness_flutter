// "Forgot your PIN?" from the LOG Fitness app, for the desk. One-for-one with
// the console's `lib/db/pin-reset-requests.ts`.
//
// `send_member_pin_sms` issues a new PIN and queues it by SMS to the phone on
// the member's record. The PIN never comes back to the app: only the masked
// number ("98172xxxxx"). Any pending request for the member closes by itself
// (delivery 'sms', a trigger on `member_pins`).
//
// RLS is the tenant boundary; no client-side `org_id` filter appears here.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'pin_reset_requests_repository.g.dart';

class PinResetRequestsRepository {
  const PinResetRequestsRepository(this._client);

  final SupabaseClient _client;

  /// Texts the member a new PIN. Returns the masked number it went to.
  ///
  /// Refusals arrive as the RPC's own sentence: "This member has no mobile
  /// number to text. Give them a PIN at the desk instead." and "SMS is not
  /// set up for this gym, so a PIN cannot be texted. Give it at the desk
  /// instead."
  Future<String> sendMemberPinSms(String memberId) {
    return guardFailures(() async {
      final dynamic raw = await _client.rpc<dynamic>(
        'send_member_pin_sms',
        params: <String, dynamic>{'p_member_id': memberId},
      );
      return raw is Map ? (raw['to'] as String? ?? '') : '';
    });
  }
}

@riverpod
PinResetRequestsRepository pinResetRequestsRepository(Ref ref) {
  return PinResetRequestsRepository(ref.watch(supabaseClientProvider));
}
