// A hand-written fake of the invite repository, shared by the invite tests.
//
// No mocktail (project convention): a class that `implements` the repository and
// throws from `noSuchMethod` for anything a test did not mean to touch. It
// records what it was asked, because "Send was not pressed" and "Send was pressed
// with these arguments" are the facts the invite screens exist to get right.
import 'dart:async';

import 'package:logfitness_flutter/data/members/app_invite.dart';
import 'package:logfitness_flutter/data/members/app_invite_repository.dart';

typedef RecordedPreview = ({
  String memberId,
  AppInviteFormat format,
  String? customBody,
  AppInviteChannel channel,
});

typedef RecordedInvite = ({
  String memberId,
  AppInviteChannel channel,
  AppInviteFormat format,
  String? customBody,
});

typedef RecordedBulk = ({
  AppInviteAudience audience,
  AppInviteChannel channel,
  AppInviteFormat format,
  String? customBody,
});

AppInvitePreview previewOf({
  String body = 'Hi Ram, get the Lord of Gyms app. PIN ••••••',
  String? subject,
  String? link = 'https://lordofgyms.com/app',
  String? problem,
  String? to = '98413xxxxx',
  bool canSms = true,
  bool canEmail = true,
  String? smsProblem,
  String? emailProblem,
  String? template = 'Hi {{first_name}}, PIN {{pin}}. Get it: {{app_link}}',
}) => AppInvitePreview(
  body: body,
  subject: subject,
  link: link,
  problem: problem,
  to: to,
  canSms: canSms,
  canEmail: canEmail,
  smsProblem: smsProblem,
  emailProblem: emailProblem,
  template: template,
);

class FakeAppInviteRepository implements AppInviteRepository {
  /// What a preview answers; a test may swap it per channel.
  AppInvitePreview Function(AppInviteChannel channel) previewFor =
      (AppInviteChannel _) => previewOf();
  Object? previewError;
  final List<RecordedPreview> previews = <RecordedPreview>[];

  String inviteTo = '98413xxxxx';
  Object? inviteError;

  /// When set, both sends wait for it, as on a real network.
  Completer<void>? gate;
  final List<RecordedInvite> invites = <RecordedInvite>[];

  AppInviteBulkCount Function(
    AppInviteAudience audience,
    AppInviteChannel channel,
  )
  countFor = (AppInviteAudience _, AppInviteChannel _) =>
      const AppInviteBulkCount(
        eligible: 12,
        noContact: 3,
        recentlyInvited: 2,
        onApp: 40,
        sampleMemberId: 'm-sample',
      );
  Object? countError;
  final List<(AppInviteAudience, AppInviteChannel)> counts =
      <(AppInviteAudience, AppInviteChannel)>[];

  AppInviteBulkSummary summary = const AppInviteBulkSummary(
    sent: 12,
    skipped: 0,
    failed: 0,
  );
  Object? bulkError;
  final List<RecordedBulk> bulks = <RecordedBulk>[];

  @override
  Future<AppInvitePreview> appInvitePreview(
    String memberId,
    AppInviteFormat format, {
    String? customBody,
    AppInviteChannel channel = AppInviteChannel.sms,
  }) async {
    previews.add((
      memberId: memberId,
      format: format,
      customBody: customBody,
      channel: channel,
    ));
    if (previewError != null) {
      throw previewError!;
    }
    return previewFor(channel);
  }

  @override
  Future<String> inviteMemberToApp(
    String memberId, {
    AppInviteChannel channel = AppInviteChannel.sms,
    AppInviteFormat format = AppInviteFormat.page,
    String? customBody,
  }) async {
    invites.add((
      memberId: memberId,
      channel: channel,
      format: format,
      customBody: customBody,
    ));
    await gate?.future;
    if (inviteError != null) {
      throw inviteError!;
    }
    return inviteTo;
  }

  @override
  Future<AppInviteBulkCount> appInviteBulkCount(
    AppInviteAudience audience, {
    AppInviteChannel channel = AppInviteChannel.sms,
  }) async {
    counts.add((audience, channel));
    if (countError != null) {
      throw countError!;
    }
    return countFor(audience, channel);
  }

  @override
  Future<AppInviteBulkSummary> inviteMembersToAppBulk(
    AppInviteAudience audience, {
    AppInviteChannel channel = AppInviteChannel.sms,
    AppInviteFormat format = AppInviteFormat.page,
    String? customBody,
  }) async {
    bulks.add((
      audience: audience,
      channel: channel,
      format: format,
      customBody: customBody,
    ));
    await gate?.future;
    if (bulkError != null) {
      throw bulkError!;
    }
    return summary;
  }

  /// What `appStateForMembers` answers for the list tests.
  Map<String, MemberAppState> appState = const <String, MemberAppState>{};
  final List<List<String>> stateAsked = <List<String>>[];

  @override
  Future<Map<String, MemberAppState>> appStateForMembers(
    List<String> memberIds,
  ) async {
    stateAsked.add(memberIds);
    return <String, MemberAppState>{
      for (final String id in memberIds)
        if (appState.containsKey(id)) id: appState[id]!,
    };
  }

  AppAdoption? adoption = const AppAdoption(
    signedIn: 120,
    invitedWaiting: 14,
    notInvited: 30,
  );

  /// How many times `appAdoption` was asked, for "was it read again".
  int adoptionReads = 0;

  @override
  Future<AppAdoption> appAdoption({List<String>? branchIds}) async {
    adoptionReads++;
    final AppAdoption? value = adoption;
    if (value == null) {
      throw StateError('adoption unavailable');
    }
    return value;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}
