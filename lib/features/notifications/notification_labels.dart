// The words the app uses for a notification's status, reason and channel.
//
// Dart twin of `logfitness_saas/lib/notifications/labels.ts` and of the short
// forms in `components/notifications/notifications-table.tsx`. The wording is
// copied, not paraphrased: a manager reading the console and a desk reading the
// phone are discussing the same row, and "Not sent" and "Skipped" are not the
// same sentence to the person being asked whether a member was told.
//
// Kept out of the widgets that use them for the same reason the console kept
// them out of `notification-filters.tsx` -- three screens read them.
import 'package:logfitness_flutter/data/notifications/notification_message.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

/// The long form, for a filter sheet.
String notificationStatusLabel(NotificationStatus status) => switch (status) {
  NotificationStatus.queued => 'Waiting to go',
  NotificationStatus.sending => 'Going out now',
  NotificationStatus.sent => 'Delivered to the gateway',
  NotificationStatus.failed => 'Failed',
  NotificationStatus.skipped => 'Not sent',
  NotificationStatus.cancelled => 'Cancelled',
};

/// The short form, for a badge or a summary chip.
String notificationStatusShort(NotificationStatus status) => switch (status) {
  NotificationStatus.queued => 'Waiting',
  NotificationStatus.sending => 'Going out',
  NotificationStatus.sent => 'Delivered',
  NotificationStatus.failed => 'Failed',
  NotificationStatus.skipped => 'Not sent',
  NotificationStatus.cancelled => 'Cancelled',
};

/// The long form of a reason.
String notificationEventLabel(NotificationEvent event) => switch (event) {
  NotificationEvent.renewalReminder => 'Renewal reminder',
  NotificationEvent.duesReminder => 'Dues reminder',
  NotificationEvent.birthdayGreeting => 'Birthday greeting',
  NotificationEvent.staffInvite => 'Staff invitation',
  NotificationEvent.testMessage => 'Test message',
  NotificationEvent.customMessage => 'Sent by hand',
  NotificationEvent.visitorWelcome => 'Visitor welcome',
  NotificationEvent.visitorFollowUp => 'Visitor follow-up',
  NotificationEvent.announcement => 'Announcement',
  NotificationEvent.memberWelcome => 'New member welcome',
  NotificationEvent.paymentReceived => 'Payment receipt',
  NotificationEvent.duesCleared => 'Balance cleared',
  NotificationEvent.membershipRenewed => 'Membership renewed',
  // Written by the server, not sent from a screen. The console's own words.
  NotificationEvent.pinReset => 'App PIN reset',
  NotificationEvent.appInvite => 'App invite',
  NotificationEvent.appInviteIos => 'App invite — iPhone link',
  NotificationEvent.appInviteAndroid => 'App invite — Android link',
  // A reason a newer server knows and this build does not. Not in the console.
  NotificationEvent.unknown => 'Other',
};

/// The short form, for a row where the recipient and the time follow it.
String notificationEventShort(NotificationEvent event) => switch (event) {
  NotificationEvent.renewalReminder => 'Renewal',
  NotificationEvent.duesReminder => 'Dues',
  NotificationEvent.birthdayGreeting => 'Birthday',
  NotificationEvent.staffInvite => 'Staff invite',
  NotificationEvent.testMessage => 'Test',
  NotificationEvent.customMessage => 'By hand',
  NotificationEvent.visitorWelcome => 'Visitor welcome',
  NotificationEvent.visitorFollowUp => 'Visitor follow-up',
  NotificationEvent.announcement => 'Announcement',
  NotificationEvent.memberWelcome => 'Welcome',
  NotificationEvent.paymentReceived => 'Receipt',
  NotificationEvent.duesCleared => 'Settled',
  NotificationEvent.membershipRenewed => 'Renewed',
  // The console's table uses the same sentence for these as its filter does.
  NotificationEvent.pinReset => 'App PIN reset',
  NotificationEvent.appInvite => 'App invite',
  NotificationEvent.appInviteIos => 'App invite — iPhone link',
  NotificationEvent.appInviteAndroid => 'App invite — Android link',
  NotificationEvent.unknown => 'Other',
};

/// What the database says when `retry_notification` is aimed at a PIN text, and
/// what the log says in its place. The console's sentence, which is the
/// database's own (`20261210050200_app_invite_pin_isolation.sql`): once such a
/// row is final its PIN is scrubbed from the body, so there is nothing left to
/// send again.
const String kPinTextCannotBeResent =
    'A PIN text cannot be sent again. Send the member a new PIN instead.';

/// The replacement for "Send again" on a PIN text that did not go out. The
/// console's two button labels (`notification-row-actions.tsx`).
String sendNewPinLabel(PinMessageKind kind) => switch (kind) {
  PinMessageKind.invite => 'Send new invite',
  PinMessageKind.reset => 'Send new PIN',
};

String notificationChannelLabel(NotificationChannel channel) =>
    switch (channel) {
      NotificationChannel.sms => 'SMS',
      NotificationChannel.viber => 'Viber',
      NotificationChannel.email => 'Email',
    };

/// What each gateway is called on a settings screen.
String notificationGatewayLabel(NotificationProviderKind provider) =>
    switch (provider) {
      NotificationProviderKind.sparrowSms => 'Sparrow SMS',
      NotificationProviderKind.aakashSms => 'Aakash SMS',
      NotificationProviderKind.smspasalSms => 'SMSPasal',
      NotificationProviderKind.viberBusiness => 'Viber Business',
      NotificationProviderKind.resendEmail => 'Resend',
      NotificationProviderKind.customHttp => 'Another gateway',
      NotificationProviderKind.logOnly => 'Log only',
      NotificationProviderKind.deviceSim => 'SIM (on device)',
      // A gateway a newer server names and this build does not.
      NotificationProviderKind.unknown => 'Other',
    };

/// What the desk may send to a member by hand.
///
/// `staff_invite` and `test_message` are absent and the database refuses them
/// too: one is not addressed to a member and the other is an owner's gateway
/// check. So are `pin_reset` and the three app invites, which the server raises
/// itself (a PIN is made as part of sending them), and `unknown`.
const List<NotificationEvent> kManualMemberEvents = <NotificationEvent>[
  NotificationEvent.duesReminder,
  NotificationEvent.renewalReminder,
  NotificationEvent.birthdayGreeting,
  NotificationEvent.customMessage,
];

/// What the desk may send to a walk-in.
///
/// Narrower on purpose: the product holds no membership and no balance for a
/// visitor, so a renewal or a dues reminder has nothing to put in the sentence,
/// and `send_visitor_notification` refuses both.
const List<NotificationEvent> kManualVisitorEvents = <NotificationEvent>[
  NotificationEvent.visitorWelcome,
  NotificationEvent.visitorFollowUp,
  NotificationEvent.customMessage,
];

/// The reasons an owner may reword.
///
/// No `announcement` in any of the three lists above or below, deliberately. A
/// broadcast is not sent one recipient at a time -- `send_member_notification`
/// and `send_visitor_notification` both refuse the event -- and its wording is
/// typed into the composer for that one send rather than saved as a template
/// somebody edits once and forgets.
///
/// The three app invites are here because the console's `EDITABLE_EVENTS`
/// lists them (`app/(app)/settings/notifications/page.tsx`); each wording has
/// to keep `{{pin}}`, which the database enforces. `pin_reset` is not: it is
/// not a template, the database writes its body. `unknown` never is.
const List<NotificationEvent> kEditableTemplateEvents = <NotificationEvent>[
  NotificationEvent.renewalReminder,
  NotificationEvent.duesReminder,
  NotificationEvent.birthdayGreeting,
  NotificationEvent.visitorWelcome,
  NotificationEvent.visitorFollowUp,
  NotificationEvent.memberWelcome,
  NotificationEvent.paymentReceived,
  NotificationEvent.duesCleared,
  NotificationEvent.membershipRenewed,
  NotificationEvent.appInvite,
  NotificationEvent.appInviteIos,
  NotificationEvent.appInviteAndroid,
];

/// The picker's wording for a manual send to a member. `custom_message` reads
/// as "Something else" here rather than "Sent by hand": in the log it describes
/// what happened, on the form it is a choice being offered.
String manualMemberEventLabel(NotificationEvent event) => switch (event) {
  NotificationEvent.customMessage => 'Something else',
  _ => notificationEventLabel(event),
};

/// The picker's wording for a manual send to a walk-in.
String manualVisitorEventLabel(NotificationEvent event) => switch (event) {
  NotificationEvent.visitorWelcome => 'Welcome / thanks for visiting',
  NotificationEvent.visitorFollowUp => 'Follow-up',
  NotificationEvent.customMessage => 'Something else',
  _ => notificationEventLabel(event),
};

/// The "no filter" row of each of the console's label maps
/// (`lib/notifications/labels.ts`, the `all:` entries). They are words, not
/// "Any" or "All": "Every message" says what the unfiltered list *is*, where
/// "All" reads as a button.
const String kEveryMessageLabel = 'Every message';
const String kEveryReasonLabel = 'Every reason';
const String kEveryChannelLabel = 'Every channel';
