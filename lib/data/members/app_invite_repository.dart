// Inviting members to the member app, and reading who is on it.
//
// The Dart counterpart of `logfitness_saas/lib/db/app-invite.ts`, plus the two
// reads the console keeps in `lib/db/members.ts` (`appStateForMembers`,
// `appAdoption`) -- they live here, not in `MembersRepository`, so that this
// feature adds a file instead of editing a busy one. Names follow the task
// brief (`appInvitePreview` is the console's `previewAppInvite`).
//
// Four RPCs, all `security definer` with the role check inside:
//   * `app_invite_preview`       desk roles; read only, nothing is queued
//   * `invite_member_to_app`     desk roles; makes a NEW PIN, queues the invite
//   * `app_invite_bulk_count`    owner and manager; read only
//   * `invite_members_to_app_bulk`  owner and manager; one new PIN per member
//
// **No PIN reaches this app.** The RPCs hand back a masked destination or
// counts. The PIN is made and sent in Postgres, and the copy staff can read is
// scrubbed there (`app_invite_pin_isolation`).
//
// **The database's own sentences are the error copy.** The invite RPCs raise
// a sentence meant for the desk -- no mobile on file, email not set up, a link
// missing, `{{pin}}` left out, member not found, a staff-linked account -- under
// SQLSTATE 23514, P0002 and 42501. The console passes exactly those three codes
// through and gives anything else a fixed fallback; [appInviteFailure] does the
// same, which is why this file does not use `guardFailures` as-is: the shared
// mapper would replace a 42501 sentence with its generic "outside the branches
// you are assigned to", and "this member's app account is also a staff login"
// is not that.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_flutter/data/members/app_invite.dart';
import 'package:logfitness_flutter/data/repository_guard.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// SQLSTATEs the invite RPCs raise with a sentence for a person. Console:
/// `READABLE_CODES`.
const Set<String> _readableCodes = <String>{'23514', 'P0002', '42501'};

/// Console copy when a call fails for a reason with no sentence of its own.
const String kPreviewFallback = 'The preview could not be loaded.';
const String kInviteFallback = 'The invite could not be sent.';
const String kCountFallback = 'The members could not be counted.';
const String kBulkFallback = 'The invites could not be sent.';

// PostgREST sometimes glues the SQLSTATE on ("P0001: ..."); it is noise here.
// Console: `rpcErrorMessage`.
final RegExp _sqlStatePrefix = RegExp(r'^[A-Z0-9]{5}:\s*');

/// Turns [error] into what the desk reads, the way the console's
/// `inviteErrorMessage` does. Visible for testing.
@visibleForTesting
AppFailure appInviteFailure(Object error, String fallback) {
  if (error is PostgrestException) {
    final String? code = error.code;
    if (code != null && _readableCodes.contains(code)) {
      final String sentence = error.message
          .replaceFirst(_sqlStatePrefix, '')
          .trim();
      if (sentence.isNotEmpty) {
        return AppFailure(
          switch (code) {
            // A refusal stays a refusal, so it is drawn as one and offered no
            // retry -- but in the RPC's own words.
            '42501' => FailureKind.refused,
            'P0002' => FailureKind.notFound,
            _ => FailureKind.invalid,
          },
          sentence,
          cause: error,
          code: code,
        );
      }
      // A readable code with nothing readable in it: the shared words, which
      // still say "refused" for a 42501.
      return mapError(error);
    }
    final AppFailure mapped = mapError(error);
    // A dead session is not "could not be sent"; everything else without a
    // sentence of its own gets the console's fixed fallback.
    if (mapped.kind == FailureKind.unauthenticated) {
      return mapped;
    }
    return AppFailure(FailureKind.unknown, fallback, cause: error, code: code);
  }
  return mapError(error);
}

Future<T> _guardInvite<T>(String fallback, Future<T> Function() body) async {
  try {
    return await body();
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(appInviteFailure(error, fallback), stackTrace);
  }
}

/// Params for `app_invite_preview`. `p_custom_body` goes only with the custom
/// format, exactly as the console sends it. Visible for testing.
@visibleForTesting
Map<String, dynamic> appInvitePreviewParams(
  String memberId,
  AppInviteFormat format, {
  String? customBody,
  AppInviteChannel channel = AppInviteChannel.sms,
}) => rpcParams(<String, dynamic>{
  'p_member_id': memberId,
  'p_format': format.wire,
  'p_custom_body': format == AppInviteFormat.custom ? customBody : null,
  'p_channel': channel.wire,
});

/// Params for `invite_member_to_app`. Visible for testing.
@visibleForTesting
Map<String, dynamic> inviteMemberToAppParams(
  String memberId, {
  required AppInviteChannel channel,
  required AppInviteFormat format,
  String? customBody,
}) => rpcParams(<String, dynamic>{
  'p_member_id': memberId,
  'p_channel': channel.wire,
  'p_format': format.wire,
  'p_custom_body': format == AppInviteFormat.custom ? customBody : null,
});

/// Params for `app_invite_bulk_count`. Visible for testing.
@visibleForTesting
Map<String, dynamic> appInviteBulkCountParams(
  AppInviteAudience audience, {
  required AppInviteChannel channel,
}) => <String, dynamic>{'p_audience': audience.wire, 'p_channel': channel.wire};

/// Params for `invite_members_to_app_bulk`. Visible for testing.
@visibleForTesting
Map<String, dynamic> inviteMembersToAppBulkParams(
  AppInviteAudience audience, {
  required AppInviteChannel channel,
  required AppInviteFormat format,
  String? customBody,
}) => rpcParams(<String, dynamic>{
  'p_audience': audience.wire,
  'p_channel': channel.wire,
  'p_format': format.wire,
  'p_custom_body': format == AppInviteFormat.custom ? customBody : null,
});

/// A repository is the only thing that touches `supabase` (PLANNING.md §6).
/// RLS and the RPCs' own role checks are the boundary, never this class.
class AppInviteRepository {
  const AppInviteRepository(this._client);

  final SupabaseClient _client;

  /// The invite as the member would read it, PIN masked. Read only; nothing
  /// is queued. Console: `previewAppInvite`.
  Future<AppInvitePreview> appInvitePreview(
    String memberId,
    AppInviteFormat format, {
    String? customBody,
    AppInviteChannel channel = AppInviteChannel.sms,
  }) {
    return _guardInvite(kPreviewFallback, () async {
      final Map<String, dynamic> row = await _client.rpc<Map<String, dynamic>>(
        'app_invite_preview',
        params: appInvitePreviewParams(
          memberId,
          format,
          customBody: customBody,
          channel: channel,
        ),
      );
      return AppInvitePreview.fromJson(row);
    });
  }

  /// Makes a new PIN and queues the invite by SMS or email. Returns the masked
  /// destination, never the PIN; the member's old PIN stops working.
  /// Console: `inviteMemberToApp`.
  Future<String> inviteMemberToApp(
    String memberId, {
    AppInviteChannel channel = AppInviteChannel.sms,
    AppInviteFormat format = AppInviteFormat.page,
    String? customBody,
  }) {
    return _guardInvite(kInviteFallback, () async {
      final Object? result = await _client.rpc<Object?>(
        'invite_member_to_app',
        params: inviteMemberToAppParams(
          memberId,
          channel: channel,
          format: format,
          customBody: customBody,
        ),
      );
      // `{result, to}`; the console reads `to ?? ''` and so does this.
      if (result is Map<String, dynamic>) {
        final Object? to = result['to'];
        return to is String ? to : '';
      }
      return '';
    });
  }

  /// Who a bulk invite would reach. Owners and managers only (the RPC checks).
  /// Console: `appInviteBulkCount`.
  Future<AppInviteBulkCount> appInviteBulkCount(
    AppInviteAudience audience, {
    AppInviteChannel channel = AppInviteChannel.sms,
  }) {
    return _guardInvite(kCountFallback, () async {
      final Map<String, dynamic> row = await _client.rpc<Map<String, dynamic>>(
        'app_invite_bulk_count',
        params: appInviteBulkCountParams(audience, channel: channel),
      );
      return AppInviteBulkCount.fromJson(row);
    });
  }

  /// Invites every eligible member; each gets their own new PIN. Counts come
  /// back, never a PIN. Console: `inviteMembersToAppBulk`.
  Future<AppInviteBulkSummary> inviteMembersToAppBulk(
    AppInviteAudience audience, {
    AppInviteChannel channel = AppInviteChannel.sms,
    AppInviteFormat format = AppInviteFormat.page,
    String? customBody,
  }) {
    return _guardInvite(kBulkFallback, () async {
      final Map<String, dynamic> row = await _client.rpc<Map<String, dynamic>>(
        'invite_members_to_app_bulk',
        params: inviteMembersToAppBulkParams(
          audience,
          channel: channel,
          format: format,
          customBody: customBody,
        ),
      );
      return AppInviteBulkSummary.fromJson(row);
    });
  }

  /// App invite and sign-in state for a page of members, in one query, keyed
  /// by member id. Console: `appStateForMembers`.
  Future<Map<String, MemberAppState>> appStateForMembers(
    List<String> memberIds,
  ) {
    return guardFailures(() async {
      if (memberIds.isEmpty) {
        return const <String, MemberAppState>{};
      }
      final PostgrestList rows = await _client
          .from('members')
          .select('id, app_invited_at, app_first_login_at, app_last_login_at')
          .inFilter('id', memberIds);
      return <String, MemberAppState>{
        for (final Map<String, dynamic> row in rows)
          row['id'] as String: MemberAppState.fromRow(row),
      };
    });
  }

  /// Active members split by app state, within the branches in view.
  /// Console: `appAdoption`.
  ///
  /// [branchIds] is the branch *picker*, not a permission: null is every
  /// branch RLS allows, and an empty list is a real filter that matches
  /// nobody (the same reading `memberStatusCounts` takes).
  Future<AppAdoption> appAdoption({List<String>? branchIds}) {
    return guardFailures(() async {
      PostgrestFilterBuilder<int> base() {
        PostgrestFilterBuilder<int> request = _client
            .from('members')
            .count(CountOption.exact)
            .eq('status', 'active')
            .isFilter('archived_at', null);
        if (branchIds != null) {
          request = request.inFilter('home_branch_id', branchIds);
        }
        return request;
      }

      final List<int> counts = await Future.wait(<Future<int>>[
        base().not('app_first_login_at', 'is', null),
        base()
            .isFilter('app_first_login_at', null)
            .not('app_invited_at', 'is', null),
        base()
            .isFilter('app_first_login_at', null)
            .isFilter('app_invited_at', null),
      ]);
      return AppAdoption(
        signedIn: counts[0],
        invitedWaiting: counts[1],
        notInvited: counts[2],
      );
    });
  }
}

/// Manual provider, like the controllers around it: this feature stays out of
/// the codegen graph apart from its freezed models.
final Provider<AppInviteRepository> appInviteRepositoryProvider =
    Provider<AppInviteRepository>(
      (Ref ref) => AppInviteRepository(ref.watch(supabaseClientProvider)),
    );
