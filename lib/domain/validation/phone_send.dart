// What the Phone screen will and will not send, decided without a widget.
//
// Mirrors `phoneSendSchema` and `phoneReplySchema` in
// `logfitness_saas/lib/validation/phone.ts`; `phone_send` (migration
// `20261206130300_sim_phone_staff_rpcs.sql`) is the second layer behind it and
// raises the same three sentences, which is why they are copied rather than
// reworded: a desk reading the app and a desk reading the console are told the
// same thing, and a number the database would refuse is refused before the
// round trip instead of after it.
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';

/// The longest message `phone_send` accepts, in characters.
///
/// Characters as Postgres's `length()` counts them -- code points -- so one
/// emoji is one, not Dart's two UTF-16 units.
const int kPhoneMaxChars = 1000;

/// The sentence for a message past [kPhoneMaxChars]. Public so a field can show
/// it while somebody is still typing, before anything is sent.
const String kTooLongMessage =
    'A message is at most $kPhoneMaxChars characters';

/// What the Phone screen sends: a cleaned number, a trimmed body, or the
/// sentence for whichever field is wrong.
class PhoneSendValidation {
  const PhoneSendValidation({this.to, this.body, this.toError, this.bodyError});

  /// The number as it will be sent, spaces and hyphens removed. Null when
  /// [toError] is set.
  final String? to;

  /// The message as it will be sent, trimmed. Null when [bodyError] is set.
  final String? body;

  final String? toError;
  final String? bodyError;

  bool get isValid => toError == null && bodyError == null;
}

/// A new message to a typed number.
PhoneSendValidation validatePhoneSend({
  required String to,
  required String body,
}) {
  final (String? number, String? toError) = _typedNumber(to);
  final (String? text, String? bodyError) = _body(body);
  return PhoneSendValidation(
    to: toError == null ? number : null,
    body: bodyError == null ? text : null,
    toError: toError,
    bodyError: bodyError,
  );
}

/// A reply in an open thread. The number is the thread's own, not typed, and
/// may be a sender name rather than a mobile, so only its shape is checked --
/// the console's `msisdnParamSchema`.
PhoneSendValidation validatePhoneReply({
  required String to,
  required String body,
}) {
  final String key = to.trim();
  final String? toError = RegExp(r'^[0-9A-Za-z+]{1,20}$').hasMatch(key)
      ? null
      : 'Unknown number';
  final (String? text, String? bodyError) = _body(body);
  return PhoneSendValidation(
    to: toError == null ? key : null,
    body: bodyError == null ? text : null,
    toError: toError,
    bodyError: bodyError,
  );
}

/// A typed number on its own, for a form that has no message: the opt-out
/// list's "Add a number". The cleaned number, or the sentence for why not.
({String? number, String? error}) validatePhoneNumber(String raw) {
  final (String? number, String? error) = _typedNumber(raw);
  return (number: number, error: error);
}

/// The console's `typedNumber`, then the database's own judgement of it.
(String?, String?) _typedNumber(String raw) {
  final String value = raw.trim();
  if (value.length < 7) return (null, 'Enter a mobile number');
  if (value.length > 20) return (null, 'That number is too long');
  if (!RegExp(r'^\+?[\d\s-]+$').hasMatch(value)) {
    return (null, 'Digits only, e.g. 98XXXXXXXX');
  }
  final String cleaned = value.replaceAll(RegExp(r'[\s-]'), '');
  // `phone_send`'s first check. Run here so the desk is not sent on a round
  // trip to hear it.
  if (normaliseMsisdn(cleaned) == null) {
    return (null, 'Enter a Nepali mobile number (98XXXXXXXX)');
  }
  return (cleaned, null);
}

(String?, String?) _body(String raw) {
  final String value = raw.trim();
  if (value.isEmpty) return (null, 'Write a message first');
  if (value.runes.length > kPhoneMaxChars) {
    return (null, kTooLongMessage);
  }
  return (value, null);
}
