// What the invite RPCs are sent, what they answer, and how a refusal reads.
//
// The repository's round trips have no seam (see `members_repository_test.dart`),
// so the parts that decide behaviour are pure functions: the RPC params, the
// models, and the failure mapping. Each is pinned to the console's own
// behaviour (`logfitness_saas/lib/db/app-invite.ts`,
// `app/(app)/members/app-invite-actions.ts`).
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/app_invite.dart';
import 'package:logfitness_flutter/data/members/app_invite_repository.dart';
import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('RPC params', () {
    test('a preview names the member, format and channel', () {
      expect(
        appInvitePreviewParams(
          'm-1',
          AppInviteFormat.ios,
          channel: AppInviteChannel.email,
        ),
        <String, dynamic>{
          'p_member_id': 'm-1',
          'p_format': 'ios',
          'p_channel': 'email',
        },
      );
    });

    test('custom text travels only with the custom format', () {
      // The console sends `p_custom_body` for `custom` and nothing otherwise, so
      // text left in the box after switching back to a saved wording is dropped.
      expect(
        appInvitePreviewParams(
          'm-1',
          AppInviteFormat.page,
          customBody: 'left over',
        ).containsKey('p_custom_body'),
        isFalse,
      );
      expect(
        appInvitePreviewParams(
          'm-1',
          AppInviteFormat.custom,
          customBody: 'Hi {{pin}}',
        )['p_custom_body'],
        'Hi {{pin}}',
      );
    });

    test('a preview defaults to SMS', () {
      expect(
        appInvitePreviewParams('m-1', AppInviteFormat.page)['p_channel'],
        'sms',
      );
    });

    test('an invite carries channel, format and member', () {
      expect(
        inviteMemberToAppParams(
          'm-1',
          channel: AppInviteChannel.sms,
          format: AppInviteFormat.android,
          customBody: 'ignored',
        ),
        <String, dynamic>{
          'p_member_id': 'm-1',
          'p_channel': 'sms',
          'p_format': 'android',
        },
      );
    });

    test('the bulk count takes audience and channel and no member', () {
      expect(
        appInviteBulkCountParams(
          AppInviteAudience.allActive,
          channel: AppInviteChannel.email,
        ),
        <String, dynamic>{'p_audience': 'all_active', 'p_channel': 'email'},
      );
    });

    test('the bulk send is the same params plus format and custom text', () {
      expect(
        inviteMembersToAppBulkParams(
          AppInviteAudience.notOnApp,
          channel: AppInviteChannel.sms,
          format: AppInviteFormat.custom,
          customBody: 'Hi {{pin}}',
        ),
        <String, dynamic>{
          'p_audience': 'not_on_app',
          'p_channel': 'sms',
          'p_format': 'custom',
          'p_custom_body': 'Hi {{pin}}',
        },
      );
    });

    test('every wire value is one the database knows', () {
      expect(
        AppInviteFormat.values.map((AppInviteFormat f) => f.wire),
        <String>['page', 'ios', 'android', 'custom'],
      );
      expect(
        AppInviteAudience.values.map((AppInviteAudience a) => a.wire),
        <String>['not_on_app', 'all_active'],
      );
      // A subset of `notification_channel` on purpose: no Viber.
      expect(
        AppInviteChannel.values.map((AppInviteChannel c) => c.wire),
        <String>['sms', 'email'],
      );
    });
  });

  group('models', () {
    test('a preview parses what app_invite_preview answers', () {
      final AppInvitePreview preview =
          AppInvitePreview.fromJson(<String, dynamic>{
            'body': 'Hi Ram, PIN ••••••',
            'subject': null,
            'link': 'https://lordofgyms.com/app',
            'problem': null,
            'to': '98413xxxxx',
            'can_sms': true,
            'can_email': false,
            'sms_problem': null,
            'email_problem': 'No email on file.',
            'template': 'Hi {{first_name}}, PIN {{pin}}.',
          });

      expect(preview.body, contains('••••••'));
      expect(preview.to, '98413xxxxx');
      expect(preview.canSms, isTrue);
      expect(preview.canEmail, isFalse);
      expect(preview.emailProblem, 'No email on file.');
      expect(preview.template, contains('{{pin}}'));
      expect(preview.problem, isNull);
    });

    test('a preview with a problem keeps its sentence', () {
      final AppInvitePreview preview =
          AppInvitePreview.fromJson(<String, dynamic>{
            'body': 'x',
            'problem': 'The download link is not set up.',
            'can_sms': true,
            'can_email': true,
          });
      expect(preview.problem, 'The download link is not set up.');
    });

    test('a bulk count parses all four reasons and the sample', () {
      final AppInviteBulkCount count =
          AppInviteBulkCount.fromJson(<String, dynamic>{
            'eligible': 12,
            'no_contact': 3,
            'recently_invited': 2,
            'on_app': 40,
            'sample_member_id': 'm-9',
          });
      expect(count.eligible, 12);
      expect(count.noContact, 3);
      expect(count.recentlyInvited, 2);
      expect(count.onApp, 40);
      expect(count.sampleMemberId, 'm-9');
    });

    test('a bulk count with nobody has no sample member', () {
      final AppInviteBulkCount count =
          AppInviteBulkCount.fromJson(<String, dynamic>{
            'eligible': 0,
            'no_contact': 0,
            'recently_invited': 0,
            'on_app': 0,
            'sample_member_id': null,
          });
      expect(count.sampleMemberId, isNull);
    });

    test('a bulk summary parses sent, skipped, failed and the first error', () {
      final AppInviteBulkSummary summary =
          AppInviteBulkSummary.fromJson(<String, dynamic>{
            'sent': 9,
            'skipped': 2,
            'failed': 1,
            'first_error': 'The download link is not set up.',
          });
      expect(summary.sent, 9);
      expect(summary.skipped, 2);
      expect(summary.failed, 1);
      expect(summary.firstError, 'The download link is not set up.');
    });

    test('MemberAppState reads the three instants off a members row', () {
      final MemberAppState state = MemberAppState.fromRow(<String, dynamic>{
        'id': 'm-1',
        'app_invited_at': '2026-12-01T05:00:00+00:00',
        'app_first_login_at': '2026-12-02T05:00:00+00:00',
        'app_last_login_at': '2026-12-09T05:00:00+00:00',
      });
      expect(state.invitedAt, DateTime.utc(2026, 12, 1, 5));
      expect(state.firstLoginAt, DateTime.utc(2026, 12, 2, 5));
      expect(state.lastLoginAt, DateTime.utc(2026, 12, 9, 5));
      expect(state.isOnApp, isTrue);
      // Signed in beats invited: the list shows one chip, "On app".
      expect(state.isInvited, isFalse);
    });

    test('invited and never signed in is "Invited"', () {
      final MemberAppState state = MemberAppState.fromRow(<String, dynamic>{
        'app_invited_at': '2026-12-01T05:00:00+00:00',
        'app_first_login_at': null,
        'app_last_login_at': null,
      });
      expect(state.isInvited, isTrue);
      expect(state.isOnApp, isFalse);
    });

    test('never invited is neither', () {
      final MemberAppState state = MemberAppState.fromRow(<String, dynamic>{});
      expect(state.isInvited, isFalse);
      expect(state.isOnApp, isFalse);
    });

    test('Member carries the four app columns', () {
      final Member member = Member.fromJson(<String, dynamic>{
        'id': 'm-1',
        'org_id': 'o-1',
        'home_branch_id': 'b-1',
        'member_code': 'M-1',
        'full_name': 'Anjali',
        'phone': '9800000000',
        'status': 'active',
        'joined_on': '2026-01-04',
        'created_at': '2026-01-04T00:00:00+00:00',
        'updated_at': '2026-01-04T00:00:00+00:00',
        'app_invited_at': '2026-12-01T05:00:00+00:00',
        'app_invited_via': 'email',
        'app_first_login_at': '2026-12-02T05:00:00+00:00',
        'app_last_login_at': '2026-12-09T05:00:00+00:00',
      });
      expect(member.status, MemberStatus.active);
      expect(member.appInvitedAt, DateTime.utc(2026, 12, 1, 5));
      expect(member.appInvitedVia, 'email');
      expect(member.appFirstLoginAt, DateTime.utc(2026, 12, 2, 5));
      expect(member.appLastLoginAt, DateTime.utc(2026, 12, 9, 5));
    });
  });

  group('appInviteFailure', () {
    AppFailure map(String? code, String message, {String fallback = 'F'}) =>
        appInviteFailure(
          PostgrestException(message: message, code: code),
          fallback,
        );

    test('a 42501 keeps the RPC sentence and stays a refusal', () {
      // Not the shared "outside the branches you are assigned to": the sentence
      // that says why is what the desk can act on.
      final AppFailure failure = map(
        '42501',
        'This member\'s app account is also a staff login; a PIN cannot be set',
      );
      expect(failure.isRefusal, isTrue);
      expect(failure.kind, FailureKind.refused);
      expect(
        failure.message,
        'This member\'s app account is also a staff login; a PIN cannot be set',
      );
    });

    test('a 23514 sentence passes through as invalid', () {
      final AppFailure failure = map(
        '23514',
        'The invite must include {{pin}} so the member can sign in.',
      );
      expect(failure.kind, FailureKind.invalid);
      expect(
        failure.message,
        'The invite must include {{pin}} so the member can sign in.',
      );
    });

    test('a P0002 is not found, in the RPC words', () {
      final AppFailure failure = map('P0002', 'Member not found');
      expect(failure.kind, FailureKind.notFound);
      expect(failure.message, 'Member not found');
    });

    test('a glued-on SQLSTATE prefix comes off', () {
      expect(
        map('23514', 'P0001: Write the invite text').message,
        'Write the invite text',
      );
    });

    test('any other code gets the fixed fallback, not the raw message', () {
      // Console: `inviteErrorMessage` hands anything outside the three codes
      // the fallback sentence.
      final AppFailure failure = map(
        'XX000',
        'internal error at line 12',
        fallback: 'The invite could not be sent.',
      );
      expect(failure.message, 'The invite could not be sent.');
      expect(failure.kind, FailureKind.unknown);
    });

    test('a dead session is still a dead session', () {
      final AppFailure failure = map('PGRST301', 'JWT expired');
      expect(failure.kind, FailureKind.unauthenticated);
    });

    test('a refusal with no sentence is still a refusal', () {
      // Nothing readable to pass on, so the shared words -- but never the
      // fixed fallback, which would turn a refusal into "could not be sent".
      final AppFailure failure = map('42501', '  ', fallback: 'F');
      expect(failure.isRefusal, isTrue);
      expect(failure.message, isNot('F'));
    });

    test('something that is not a Postgres error maps the shared way', () {
      final AppFailure failure = appInviteFailure(StateError('boom'), 'F');
      expect(failure.kind, FailureKind.unknown);
    });
  });
}
