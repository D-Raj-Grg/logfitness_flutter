// Everything the app asks the database about the gym's SIM phone.
//
// Mirrors `logfitness_saas/lib/db/phone.ts`, one export for one method. The
// names follow the RPCs they call (`phone_conversations` ->
// [phoneConversations]) where the console's are verb-first, and the mapping is
// this table, so parity stays mechanically auditable:
//
//   listPhoneConversations  -> phoneConversations
//   getPhoneThread          -> phoneThread
//   markPhoneThreadRead     -> phoneMarkRead
//   markPhoneCallsSeen      -> phoneMarkCallsSeen
//   phoneUnreadCounts       -> phoneUnreadCounts
//   sendPhoneSms            -> phoneSend
//   listSimCalls            -> listSimCalls
//   listSmsOptOuts          -> listSmsOptOuts
//   setPhoneOptOut          -> phoneSetOptOut
//
// NOT mirrored, deliberately: `setCallForwarding`, `setSmsDeliveryReports` and
// the SIM modem settings behind them. Forwarding, delivery reports and the SIM
// itself stay on the console (TASKS.md, 2.0 parity programme) -- they queue a
// command to a device and are the owner's, once, at set-up.
//
// Reading and replying is owner and manager: every RPC starts with
// `phone_staff_org()`, which raises 42501 for anyone else, and the call log and
// opt-outs are read under the same RLS rule. `phone_set_opt_out` is owner only.
// The RPCs run under `guardPhoneRpc`, which keeps the database's own refusal
// sentence; the two table reads run under `guardFailures`, whose generic
// refusal line is the right one for a row-level policy.
// Nothing here filters by `org_id`; RLS is the tenant boundary.
//
// A repository is the only thing that touches `supabase` (PLANNING.md §6).
// Controllers call repositories; widgets call controllers.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/phone/phone_failure.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

part 'phone_repository.g.dart';

class PhoneRepository {
  const PhoneRepository(this._client);

  final SupabaseClient _client;

  static const String _calls = 'sim_calls';
  static const String _optOuts = 'sms_opt_outs';

  /// One row per number that wrote to the gym or got a message typed on the
  /// phone page, newest first. Reminders and announcements alone do not open
  /// a conversation.
  ///
  /// [search] is a name or part of a number; the database matches both.
  Future<List<PhoneConversation>> phoneConversations({
    String? search,
    int limit = 50,
  }) {
    return guardPhoneRpc(() async {
      final dynamic result = await _client.rpc<dynamic>(
        'phone_conversations',
        params: phoneConversationsParams(search: search, limit: limit),
      );
      return _jsonList(
        result,
      ).map(PhoneConversation.fromJson).toList(growable: false);
    });
  }

  /// Every SMS to and from [msisdn], oldest first, and who the number is.
  Future<PhoneThread> phoneThread(String msisdn, {int limit = 100}) {
    return guardPhoneRpc(() async {
      final dynamic result = await _client.rpc<dynamic>(
        'phone_thread',
        params: <String, dynamic>{'p_msisdn': msisdn, 'p_limit': limit},
      );
      return PhoneThread.fromJson(_jsonMap(result));
    });
  }

  /// Marks every unread inbound message from [msisdn] read. Returns how many
  /// changed.
  Future<int> phoneMarkRead(String msisdn) {
    return guardPhoneRpc(() async {
      final dynamic changed = await _client.rpc<dynamic>(
        'phone_mark_read',
        params: <String, dynamic>{'p_msisdn': msisdn},
      );
      return changed is num ? changed.toInt() : 0;
    });
  }

  /// Marks every unseen call seen. Returns how many changed.
  Future<int> phoneMarkCallsSeen() {
    return guardPhoneRpc(() async {
      final dynamic changed = await _client.rpc<dynamic>(
        'phone_mark_calls_seen',
      );
      return changed is num ? changed.toInt() : 0;
    });
  }

  /// Unread SMS and unseen calls, for the menu badge and the tab counts.
  Future<PhoneUnreadCounts> phoneUnreadCounts() {
    return guardPhoneRpc(() async {
      final dynamic result = await _client.rpc<dynamic>('phone_unread_counts');
      return PhoneUnreadCounts.fromJson(result);
    });
  }

  /// Queues an SMS to [to] from the gym SIM. It goes out within a minute, not
  /// now -- the answer is "queued", never "sent".
  ///
  /// `phone_send` normalises the number and raises its own sentences ("Enter a
  /// Nepali mobile number (98XXXXXXXX)", "Write a message first", "A message
  /// is at most 1000 characters"); they reach the screen as written. It also
  /// marks the thread read -- replying counts as reading.
  Future<PhoneSendResult> phoneSend(String to, String body) {
    return guardPhoneRpc(() async {
      final dynamic result = await _client.rpc<dynamic>(
        'phone_send',
        params: <String, dynamic>{'p_to': to, 'p_body': body},
      );
      return PhoneSendResult.fromJson(_jsonMap(result));
    });
  }

  /// The call log, newest first, one page of [pageSize].
  ///
  /// Names are looked up in one query per kind rather than through an embed,
  /// as the console does: both foreign keys are composite (id, org_id) and the
  /// join hint is a worse thing to maintain than a map. A name RLS hides
  /// (another branch's member, for a manager) is left null and the screen
  /// shows the number.
  Future<SimCallPage> listSimCalls({int page = 1, int pageSize = 50}) {
    return guardFailures(() async {
      final int from = (page - 1) * pageSize;
      final PostgrestResponse<PostgrestList> response = await _client
          .from(_calls)
          .select()
          .order('started_at', ascending: false)
          // A unique last sort key, or a row can land on two pages while
          // another lands on none.
          .order('id', ascending: false)
          .range(from, from + pageSize - 1)
          .count(CountOption.exact);

      final List<SimCall> calls = response.data
          .map(SimCall.fromJson)
          .toList(growable: false);

      final Set<String> memberIds = <String>{
        for (final SimCall call in calls)
          if (call.memberId != null) call.memberId!,
      };
      final Set<String> visitorIds = <String>{
        for (final SimCall call in calls)
          if (call.visitorId != null) call.visitorId!,
      };
      final List<Map<String, String>> names = await Future.wait(
        <Future<Map<String, String>>>[
          _namesOf('members', memberIds),
          _namesOf('visitors', visitorIds),
        ],
      );
      final Map<String, String> memberNames = names[0];
      final Map<String, String> visitorNames = names[1];

      return SimCallPage(
        rows: <SimCall>[
          for (final SimCall call in calls)
            call.copyWith(
              memberName: memberNames[call.memberId],
              visitorName: visitorNames[call.visitorId],
            ),
        ],
        total: response.count,
        page: page,
        pageSize: pageSize,
      );
    });
  }

  Future<Map<String, String>> _namesOf(String table, Set<String> ids) async {
    if (ids.isEmpty) return const <String, String>{};
    final PostgrestList rows = await _client
        .from(table)
        .select('id, full_name')
        .inFilter('id', ids.toList(growable: false));
    return <String, String>{
      for (final Map<String, dynamic> row in rows)
        row['id'] as String: row['full_name'] as String,
    };
  }

  /// Numbers that get no offers, newest first.
  Future<List<SmsOptOut>> listSmsOptOuts({int limit = 500}) {
    return guardFailures(() async {
      final PostgrestList rows = await _client
          .from(_optOuts)
          .select()
          .order('created_at', ascending: false)
          .limit(limit);
      return rows.map(SmsOptOut.fromJson).toList(growable: false);
    });
  }

  /// Stops ([out] true) or restarts ([out] false) offers to [msisdn].
  /// Owner only: anyone else gets 42501, "Only the owner can change who gets
  /// offers", and [phoneFailure] keeps that sentence as written.
  Future<void> phoneSetOptOut(String msisdn, {required bool out}) {
    return guardPhoneRpc(() async {
      await _client.rpc<dynamic>(
        'phone_set_opt_out',
        params: <String, dynamic>{'p_msisdn': msisdn, 'p_out': out},
      );
    });
  }
}

/// The arguments `phone_conversations` is called with.
///
/// An empty or blank [search] is "no search" and is left out, so the function's
/// own `default null` applies -- the console sends `undefined`, and an explicit
/// empty string would reach `nullif(btrim(...), '')` as a search for nothing.
Map<String, dynamic> phoneConversationsParams({
  String? search,
  required int limit,
}) {
  final String? term = search?.trim();
  return rpcParams(<String, dynamic>{
    'p_search': (term == null || term.isEmpty) ? null : term,
    'p_limit': limit,
  });
}

/// A `jsonb` object RPC result as a map.
Map<String, dynamic> _jsonMap(Object? result) =>
    Map<String, dynamic>.from(result! as Map<dynamic, dynamic>);

/// A `jsonb` array RPC result as maps. `null` is an empty list, as the
/// console's `?? []`.
List<Map<String, dynamic>> _jsonList(Object? result) => <Map<String, dynamic>>[
  for (final Object? item in (result as List<dynamic>?) ?? const <dynamic>[])
    Map<String, dynamic>.from(item! as Map<dynamic, dynamic>),
];

@riverpod
PhoneRepository phoneRepository(Ref ref) {
  return PhoneRepository(ref.watch(supabaseClientProvider));
}
