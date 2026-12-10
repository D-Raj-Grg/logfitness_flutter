// What the member-app invite wording must look like, decided without a widget.
//
// Dart port of `appInvitePinOk` and its sentences in
// `logfitness_saas/lib/validation/notifications.ts`, plus the 480-character cap
// from `lib/validation/members.ts`. The same check runs in two places here --
// the "custom" invite text in the invite sheet, and the three saved invite
// wordings (`app_invite`, `app_invite_ios`, `app_invite_android`) in the
// template editor -- so it lives in one file rather than in either screen.
//
// Why `{{pin}}` is policed at all: an invite carries the member's new PIN, and
// the database scrubs those six digits out of every copy staff can read
// (`app_invite_pin_ok` in `20261210050500_app_invite_pin_bounds_strict.sql`).
// That scrub only leaves nothing behind when no letter, digit or other
// placeholder touches the token, so the database refuses wording that breaks
// the rule. This is the same line drawn where the form can say why, instead of
// after a round trip. The database stays the second layer.
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

/// Longest custom invite text the RPC accepts (`app_invite_render`).
const int kAppInviteCustomMax = 480;

/// Console copy for a custom text over [kAppInviteCustomMax].
const String kAppInviteCustomTooLong =
    'The invite text is too long (480 characters at most).';

/// Shown when the wording fails [appInvitePinOk]. Verbatim from the console.
const String kAppInvitePinMessage =
    'The invite must include {{pin}} on its own, with a space or punctuation '
    'around it.';

/// Shown when a saved invite's subject carries the token. Verbatim.
const String kAppInvitePinSubjectMessage =
    'Keep {{pin}} out of the subject; it goes in the message only.';

/// The how-to-fix line that sits beside [kAppInvitePinMessage]. Verbatim.
const String kAppInvitePinHint =
    'Put a space before {{pin}} and a space (or . , ! then a space) after it.';

/// The three events whose wording must keep `{{pin}}`: the invite wordings the
/// gym can edit. `pin_reset` is not here -- the database writes its body.
const List<NotificationEvent> kAppInviteEvents = <NotificationEvent>[
  NotificationEvent.appInvite,
  NotificationEvent.appInviteIos,
  NotificationEvent.appInviteAndroid,
];

/// The placeholders an invite can use, in the console's order (`PLACEHOLDERS`
/// in `member-app-access.tsx`, `INVITE_VARIABLES` in the template editor).
/// `login_id` is the member's card number, else their phone.
const List<String> kAppInvitePlaceholders = <String>[
  'first_name',
  'member_name',
  'gym_name',
  'login_id',
  'pin',
  'app_link',
  'ios_link',
  'android_link',
];

/// Whether [event] is one of the invite wordings. The console's
/// `APP_INVITE_EVENTS.includes(event)`.
bool isAppInviteEvent(NotificationEvent event) =>
    kAppInviteEvents.contains(event);

// Before `{{pin}}` only the start or whitespace may sit.
final RegExp _touchesBefore = RegExp(r'\S\{\{pin\}\}', unicode: true);

// After it: the end, whitespace, or one of . , ! ; : ) followed by whitespace
// or the end -- so the PIN can never sit inside an address or a word.
final RegExp _touchesAfter = RegExp(
  r'\{\{pin\}\}([^\s.,!;:)]|[.,!;:)]\S)',
  unicode: true,
);

/// Mirrors `public.app_invite_pin_ok()`: `{{pin}}` is present and no letter,
/// digit or other placeholder touches it, so scrubbing the six digits leaves
/// nothing of the PIN behind.
bool appInvitePinOk(String text) =>
    text.contains('{{pin}}') &&
    !_touchesBefore.hasMatch(text) &&
    !_touchesAfter.hasMatch(text);
