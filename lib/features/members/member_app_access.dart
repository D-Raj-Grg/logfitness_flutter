// A member's "Mobile app" row and the "App activity" under it.
//
// Port of `logfitness_saas/components/members/member-app-access.tsx` (the row)
// and `member-app-log.tsx` (the activity), with the words copied: the status
// sentence, the button label and the activity titles are the console's, so a
// desk reading either surface is told the same thing about the same member.
//
// The row says where the member stands -- not invited, invited, signed in -- and
// opens the invite sheet. The activity lists each invite and what became of it,
// plus the member's sign-ins.
//
// **A queued invite is invisible to staff, on purpose.** It carries the PIN, so
// RLS hides it from `notification_messages` until it has been sent (the Forgot
// PIN rules). That is why the activity cannot just list messages: an
// `app_invited_at` newer than every visible invite is the invite still going
// out, and reads as "Sending...". Without that, an invite pressed ten seconds ago
// would be absent from the log and the desk would press it again -- and every
// press makes a new PIN.
//
// `accepted_at` + `auth_user_id` is the old email sign-up, kept as "active" for
// members who linked an account that way.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/members/member.dart';
import 'package:logfitness_flutter/data/notifications/notification_message.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/members/app_invite_sheet.dart';
import 'package:logfitness_flutter/features/notifications/send_message_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart'
    show StaffCapability;

/// How the "Mobile app" row reads. Console: `AccessTone`.
enum AppAccessTone { ok, warn, idle }

/// Where a member stands with the app: the dot colour, the sentence, and which
/// button label applies.
@immutable
class MemberAppAccessStatus {
  const MemberAppAccessStatus({
    required this.tone,
    required this.text,
    required this.active,
    required this.invited,
  });

  final AppAccessTone tone;
  final String text;

  /// Signed in to the app, or linked an account the old email way.
  final bool active;

  /// Has been sent an invite at some point.
  final bool invited;

  /// "Send new invite" once there is anything to replace, else the first one.
  String get buttonLabel =>
      active || invited ? 'Send new invite' : 'Invite to the app';
}

/// The row's status. Console: the top of `MemberAppAccess`.
MemberAppAccessStatus memberAppAccessStatus(Member member) {
  final bool legacyActive =
      member.authUserId != null && member.acceptedAt != null;
  final DateTime? firstLogin = member.appFirstLoginAt;
  final DateTime? invitedAt = member.appInvitedAt;

  AppAccessTone tone = AppAccessTone.idle;
  String text = 'Not invited yet';
  if (firstLogin != null) {
    tone = AppAccessTone.ok;
    text = 'Signed in to the app ${formatDate(firstLogin)}';
  } else if (legacyActive) {
    tone = AppAccessTone.ok;
    text = 'Active since ${formatDate(member.acceptedAt!)}';
  } else if (invitedAt != null) {
    tone = AppAccessTone.warn;
    final String via = switch (member.appInvitedVia) {
      'sms' => ' by SMS',
      'email' => ' by email',
      _ => '',
    };
    text = 'Invited ${formatDate(invitedAt)}$via';
  }

  return MemberAppAccessStatus(
    tone: tone,
    text: text,
    active: firstLogin != null || legacyActive,
    invited: invitedAt != null,
  );
}

/// How an activity line is coloured. Console: the `TONE` map.
enum AppActivityTone { ok, warn, bad, idle }

/// One line of "App activity".
@immutable
class AppActivityEntry {
  const AppActivityEntry({
    required this.at,
    required this.title,
    required this.detail,
    required this.tone,
  });

  final DateTime at;
  final String title;
  final String detail;
  final AppActivityTone tone;
}

const Set<NotificationEvent> _inviteEvents = <NotificationEvent>{
  NotificationEvent.appInvite,
  NotificationEvent.appInviteIos,
  NotificationEvent.appInviteAndroid,
};

String _formatLabel(NotificationEvent event) => switch (event) {
  NotificationEvent.appInvite => 'download page',
  NotificationEvent.appInviteIos => 'iPhone link',
  NotificationEvent.appInviteAndroid => 'Android link',
  _ => 'invite',
};

/// What became of one invite message. Console: `inviteOutcome`.
({String text, AppActivityTone tone}) appInviteOutcome(
  NotificationMessage message,
) {
  switch (message.status) {
    case NotificationStatus.failed:
      return (
        text: message.lastError != null
            ? 'Failed: ${message.lastError}'
            : 'Failed',
        tone: AppActivityTone.bad,
      );
    case NotificationStatus.skipped:
    case NotificationStatus.cancelled:
      return (text: 'Not sent', tone: AppActivityTone.bad);
    case NotificationStatus.sent:
      if (message.deliveryStatus == 'delivered') {
        return (
          text: message.deliveredAt != null
              ? 'Delivered ${formatDateTime(message.deliveredAt!)}'
              : 'Delivered',
          tone: AppActivityTone.ok,
        );
      }
      if (message.deliveryStatus == 'failed') {
        return (
          text: 'Sent, phone did not receive it',
          tone: AppActivityTone.bad,
        );
      }
      return (
        text: message.sentAt != null
            ? 'Sent ${formatDateTime(message.sentAt!)}'
            : 'Sent',
        tone: AppActivityTone.ok,
      );
    case NotificationStatus.queued:
    case NotificationStatus.sending:
      return (text: 'Sending...', tone: AppActivityTone.idle);
  }
}

/// The ten newest lines of a member's app activity, newest first.
///
/// [messages] is the member's own log, newest first. Pass null when it could not
/// be read: the sign-ins still show, but the "Sending..." guess is skipped,
/// because with no log to compare against *every* invite would look unsent.
List<AppActivityEntry> appActivityEntries({
  required Member member,
  required List<NotificationMessage>? messages,
}) {
  final DateTime? invitedAt = member.appInvitedAt;
  final DateTime? firstLogin = member.appFirstLoginAt;
  final DateTime? lastLogin = member.appLastLoginAt;
  final List<NotificationMessage> invites = <NotificationMessage>[
    for (final NotificationMessage m
        in messages ?? const <NotificationMessage>[])
      if (_inviteEvents.contains(m.event)) m,
  ];
  final DateTime? newestVisible = invites.firstOrNull?.createdAt;
  // Five seconds of slack: the invite stamps `app_invited_at` and queues the
  // message in one transaction, so a visible invite is within moments of it.
  final bool pending =
      messages != null &&
      invitedAt != null &&
      (newestVisible == null ||
          invitedAt.difference(newestVisible) > const Duration(seconds: 5));

  final List<AppActivityEntry> entries = <AppActivityEntry>[
    if (lastLogin != null && lastLogin != firstLogin)
      AppActivityEntry(
        at: lastLogin,
        title: 'Last signed in to the app',
        detail: '',
        tone: AppActivityTone.ok,
      ),
    if (firstLogin != null)
      AppActivityEntry(
        at: firstLogin,
        title: 'First signed in to the app',
        detail: '',
        tone: AppActivityTone.ok,
      ),
    if (pending)
      AppActivityEntry(
        at: invitedAt,
        title:
            'Invite ${member.appInvitedVia == 'email' ? 'by email' : 'by SMS'}',
        detail: 'Sending...',
        tone: AppActivityTone.idle,
      ),
    for (final NotificationMessage m in invites)
      AppActivityEntry(
        at: m.createdAt,
        title:
            'Invite by ${m.channel == NotificationChannel.email ? 'email' : 'SMS'} '
            '(${_formatLabel(m.event)})',
        detail: appInviteOutcome(m).text,
        tone: appInviteOutcome(m).tone,
      ),
  ];

  // `List.sort` is not stable; the original position breaks a tie so two lines
  // stamped the same instant keep their order.
  final List<(int, AppActivityEntry)> indexed = <(int, AppActivityEntry)>[
    for (final (int i, AppActivityEntry e) in entries.indexed) (i, e),
  ];
  indexed.sort(((int, AppActivityEntry) a, (int, AppActivityEntry) b) {
    final int byTime = b.$2.at.compareTo(a.$2.at);
    return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
  });
  return <AppActivityEntry>[
    for (final (int, AppActivityEntry) e in indexed.take(10)) e.$2,
  ];
}

/// The member's app row and activity, for the profile's Actions tab.
///
/// A [Column], not a scrollable, like the panel it sits in. The host decides
/// whether to mount it: `MemberAdminPanel` does so for
/// [StaffCapability.inviteToApp] only, since `member_pin_authorize` refuses a
/// trainer and a row whose only button is refused is noise (UX only -- the RPC
/// refuses independently).
class MemberAppAccess extends StatelessWidget {
  const MemberAppAccess({required this.member, super.key});

  final Member member;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final MemberAppAccessStatus status = memberAppAccessStatus(member);
    final Color dot = switch (status.tone) {
      AppAccessTone.ok => scheme.primary,
      AppAccessTone.warn => Colors.amber.shade700,
      AppAccessTone.idle => scheme.onSurfaceVariant.withValues(alpha: 0.4),
    };

    return Padding(
      padding: const EdgeInsets.all(Brand.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              CircleAvatar(
                radius: 18,
                backgroundColor: scheme.surfaceContainerHighest,
                foregroundColor: scheme.onSurfaceVariant,
                child: const Icon(Icons.smartphone, size: 18),
              ),
              const SizedBox(width: Brand.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Mobile app', style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    // A dot and a sentence, so colour is never the only signal.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: 6, right: 8),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: dot,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            status.text,
                            key: const ValueKey<String>('member-app-status'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Brand.spaceSm),
          Align(
            alignment: Alignment.centerLeft,
            child: status.active
                ? TextButton(
                    key: const ValueKey<String>('member-app-invite'),
                    onPressed: () =>
                        showAppInviteSheet(context, memberId: member.id),
                    child: Text(status.buttonLabel),
                  )
                : OutlinedButton(
                    key: const ValueKey<String>('member-app-invite'),
                    onPressed: () =>
                        showAppInviteSheet(context, memberId: member.id),
                    child: Text(status.buttonLabel),
                  ),
          ),
          _AppActivity(member: member),
        ],
      ),
    );
  }
}

/// "App activity": each invite, what became of it, and the sign-ins. Hidden
/// while there is nothing to say.
class _AppActivity extends ConsumerWidget {
  const _AppActivity({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<NotificationMessage>> messages = ref.watch(
      memberMessagesProvider(member.id),
    );
    // Still loading: say nothing rather than flash "Sending..." for an invite
    // whose log has not arrived. A failed read falls back to the sign-ins.
    if (messages.isLoading && !messages.hasValue) {
      return const SizedBox.shrink();
    }
    final List<AppActivityEntry> entries = appActivityEntries(
      member: member,
      messages: messages.value,
    );
    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: Brand.spaceSm),
      child: Column(
        key: const ValueKey<String>('member-app-activity'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'App activity',
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Brand.spaceXs),
          for (final AppActivityEntry entry in entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: entry.title,
                        style: theme.textTheme.bodyMedium,
                        children: <InlineSpan>[
                          if (entry.detail.isNotEmpty)
                            TextSpan(
                              text: '  ${entry.detail}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: switch (entry.tone) {
                                  AppActivityTone.ok => scheme.primary,
                                  AppActivityTone.warn => Colors.amber.shade800,
                                  AppActivityTone.bad => scheme.error,
                                  AppActivityTone.idle =>
                                    scheme.onSurfaceVariant,
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: Brand.spaceSm),
                  Text(
                    formatDateTime(entry.at),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
