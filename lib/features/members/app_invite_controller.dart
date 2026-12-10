// Inviting members to the member app: the live preview, the bulk head-count,
// the send, and who is on the app.
//
// Widgets call controllers; controllers call `AppInviteRepository`
// (PLANNING.md §6). Declared by hand, not with `@riverpod`, to stay out of the
// codegen graph -- the same choice `member_admin_controller.dart` makes.
//
// THE PREVIEW IS A PROVIDER KEYED BY ITS INPUTS, on purpose. The preview is the
// database's own rendering of the invite, so what the desk reads is what goes
// out; and the console only enables Send while the preview on screen was
// rendered for the inputs on screen (`previewKey === currentKey`). A family
// provider keyed by `(member, format, channel, custom text)` gives that for
// free: a new input is a new provider, which starts empty, so a stale answer
// can never be mistaken for the current one -- and the old one is dropped.
//
// **No PIN passes through here.** `send` / `sendBulk` return a sentence for the
// toast built from a masked destination or from counts. The PIN is made and
// texted inside Postgres.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/members/app_invite.dart';
import 'package:logfitness_flutter/data/members/app_invite_repository.dart';
import 'package:logfitness_flutter/data/members/member_list_query.dart'
    show defaultMemberPageSize;
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/members/member_detail_controller.dart';
import 'package:logfitness_flutter/features/notifications/send_message_controller.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

/// Riverpod 3 retries a failed provider ten times over about 38 s. The invite
/// reads fail for a reason that does not change on a retry -- the database
/// refused custom text with no `{{pin}}`, a typed link, a missing contact, or
/// this role -- so a retry only keeps the sentence waiting on a spinner.
Duration? _neverRetry(int retryCount, Object error) => null;

/// The inputs a preview is rendered for. A record, so two equal requests are
/// the same provider.
typedef AppInvitePreviewRequest = ({
  String memberId,
  AppInviteFormat format,
  AppInviteChannel channel,
  String? customBody,
});

/// The inputs a bulk head-count is for.
typedef AppInviteBulkKey = ({
  AppInviteAudience audience,
  AppInviteChannel channel,
});

/// The invite as the member would read it, PIN masked. Read only.
///
/// `customBody` is carried only for the custom format, so typing in the text
/// box does not re-render a preview that does not use it.
final appInvitePreviewProvider = FutureProvider.autoDispose
    .family<AppInvitePreview, AppInvitePreviewRequest>((
      Ref ref,
      AppInvitePreviewRequest request,
    ) {
      return ref
          .watch(appInviteRepositoryProvider)
          .appInvitePreview(
            request.memberId,
            request.format,
            customBody: request.customBody,
            channel: request.channel,
          );
    }, retry: _neverRetry);

/// How many members a bulk invite would reach. Owners and managers only; the
/// RPC refuses anyone else and that refusal is the provider's error.
final appInviteBulkCountProvider = FutureProvider.autoDispose
    .family<AppInviteBulkCount, AppInviteBulkKey>((
      Ref ref,
      AppInviteBulkKey key,
    ) {
      return ref
          .watch(appInviteRepositoryProvider)
          .appInviteBulkCount(key.audience, channel: key.channel);
    }, retry: _neverRetry);

/// A set of member ids, compared by contents, so a family can be keyed on "this
/// page of the list". Sorted and de-duplicated, like `MemberPhotoPaths`.
@immutable
class MemberIdSet {
  MemberIdSet(Iterable<String> ids)
    : ids = List<String>.unmodifiable(<String>{...ids}.toList()..sort());

  final List<String> ids;

  @override
  bool operator ==(Object other) =>
      other is MemberIdSet && listEquals(other.ids, ids);

  @override
  int get hashCode => Object.hashAll(ids);
}

/// How many rows the list asks the database about at once. Bounded so the
/// `in (...)` filter never grows with how far the desk has scrolled.
///
/// One page, on purpose: chunks that line up with the pages keep their key when
/// the next page is appended, so the chips already on screen are not thrown
/// away and re-fetched on every "load more" (a 50-id chunk would be re-keyed
/// by each page that lands inside it).
const int kAppStateChunk = defaultMemberPageSize;

/// Invite and sign-in state for one chunk of the list -- what the "On app" and
/// "Invited" chips read. A failed read is just no chips: the list is the
/// product, the chips are a courtesy.
final memberAppStateProvider = FutureProvider.autoDispose
    .family<Map<String, MemberAppState>, MemberIdSet>((
      Ref ref,
      MemberIdSet members,
    ) {
      return ref
          .watch(appInviteRepositoryProvider)
          .appStateForMembers(members.ids);
    });

/// Active members split by app state, for the branches the shell is looking at.
final memberAppAdoptionProvider = FutureProvider.autoDispose<AppAdoption>((
  Ref ref,
) {
  final BranchScope scope = ref.watch(branchScopeProvider);
  return ref
      .watch(appInviteRepositoryProvider)
      .appAdoption(branchIds: scope.effectiveBranchIds);
});

/// The result of one invite. A screen either says what was queued or says why
/// nothing was.
sealed class AppInviteOutcome {
  const AppInviteOutcome();
}

class AppInviteSucceeded extends AppInviteOutcome {
  const AppInviteSucceeded(this.message);

  /// What the toast says. Built from a masked destination or from counts.
  final String message;
}

class AppInviteFailed extends AppInviteOutcome {
  const AppInviteFailed(this.failure);

  final AppFailure failure;

  /// The database refused: wrong role, another branch's member, a staff-linked
  /// account. Not something to retry.
  bool get isRefusal => failure.isRefusal;
}

/// Console copy for the single send's toast: `Invite queued to ${to}`.
String appInviteSentMessage(String to) => 'Invite queued to $to';

/// Console copy for the bulk toast, verbatim, plus the first failure's
/// sentence when something failed -- the console's toast drops it, but a bare
/// "3 failed" leaves the desk guessing what to fix.
String appInviteBulkMessage(
  AppInviteBulkSummary summary,
  AppInviteChannel channel,
) {
  final String noContact = channel == AppInviteChannel.sms ? 'mobile' : 'email';
  final String failed = summary.firstError == null
      ? ', ${summary.failed} failed'
      : ', ${summary.failed} failed (${summary.firstError})';
  return 'Invites queued for ${summary.sent} '
      'member${summary.sent == 1 ? '' : 's'}'
      '${summary.skipped > 0 ? ', ${summary.skipped} skipped (no $noContact)' : ''}'
      '${summary.failed > 0 ? failed : ''}';
}

/// Sends the invite: one member, or every eligible member.
class AppInviteController extends Notifier<bool> {
  @override
  bool build() => false; // true while a send is in flight

  /// Makes a new PIN and queues the invite for one member.
  Future<AppInviteOutcome> send({
    required String memberId,
    required AppInviteChannel channel,
    required AppInviteFormat format,
    String? customBody,
  }) {
    return _run(() async {
      final String to = await ref
          .read(appInviteRepositoryProvider)
          .inviteMemberToApp(
            memberId,
            channel: channel,
            format: format,
            customBody: customBody,
          );
      // The profile (its "Mobile app" row), the member's own log, and the list
      // chips all read the invite just stamped.
      ref.invalidate(memberProfileProvider(memberId));
      ref.invalidate(memberMessagesProvider(memberId));
      return appInviteSentMessage(to);
    });
  }

  /// Invites every eligible member; each gets their own new PIN.
  Future<AppInviteOutcome> sendBulk({
    required AppInviteAudience audience,
    required AppInviteChannel channel,
    required AppInviteFormat format,
    String? customBody,
  }) {
    return _run(() async {
      final AppInviteBulkSummary summary = await ref
          .read(appInviteRepositoryProvider)
          .inviteMembersToAppBulk(
            audience,
            channel: channel,
            format: format,
            customBody: customBody,
          );
      return appInviteBulkMessage(summary, channel);
    });
  }

  Future<AppInviteOutcome> _run(Future<String> Function() action) async {
    if (state) {
      // A double tap is not a second invite -- every send makes a new PIN.
      return const AppInviteFailed(
        AppFailure(FailureKind.invalid, 'That invite is already being sent.'),
      );
    }
    state = true;
    try {
      final String message = await action();
      ref
        ..invalidate(memberAppStateProvider)
        ..invalidate(memberAppAdoptionProvider);
      return AppInviteSucceeded(message);
    } catch (error, stackTrace) {
      return AppInviteFailed(mapError(error, stackTrace));
    } finally {
      state = false;
    }
  }
}

final appInviteControllerProvider = NotifierProvider<AppInviteController, bool>(
  AppInviteController.new,
);
