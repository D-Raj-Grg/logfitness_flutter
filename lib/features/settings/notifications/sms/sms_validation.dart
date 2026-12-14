// The checks and the copy of the SIM forms, from the console's
// `lib/validation/notifications.ts` and `sms-routing-card.tsx`. The bounds
// mirror the database's, so a value it would refuse is refused here with a
// sentence instead.

/// A whole number in [min]..[max], or the sentence saying why not.
({int? value, String? error}) _wholeNumber(
  String text, {
  required int min,
  required int max,
  required String below,
  required String above,
  String empty = 'Enter a number',
  String fraction = 'Whole numbers only',
}) {
  final num? parsed = num.tryParse(text.trim());
  if (parsed == null || !parsed.isFinite) return (value: null, error: empty);
  if (parsed != parsed.roundToDouble()) return (value: null, error: fraction);
  if (parsed < min) return (value: null, error: below);
  if (parsed > max) return (value: null, error: above);
  return (value: parsed.toInt(), error: null);
}

({int? value, String? error}) validateDailyLimit(String text) => _wholeNumber(
  text,
  min: 1,
  max: 2000,
  below: 'At least 1',
  above: 'At most 2000 a day',
);

({int? value, String? error}) validateSendGap(String text) => _wholeNumber(
  text,
  min: 5,
  max: 300,
  below: 'At least 5 seconds',
  above: 'At most 300 seconds',
  fraction: 'Whole seconds only',
);

({int? value, String? error}) validateNetworkPause(String text) => _wholeNumber(
  text,
  min: 0,
  max: 240,
  below: '0 turns it off',
  above: 'At most 240 minutes',
  fraction: 'Whole minutes only',
);

({int? value, String? error}) validateRetryMax(String text) => _wholeNumber(
  text,
  min: 1,
  max: 10,
  below: 'At least 1 try',
  above: 'At most 10 tries',
);

({int? value, String? error}) validateGiveUpHours(String text) => _wholeNumber(
  text,
  min: 1,
  max: 72,
  below: 'At least 1 hour',
  above: 'At most 72 hours',
  empty: 'Enter a number of hours',
  fraction: 'Whole hours only',
);

/// Null when fine. Blank is fine: it clears the code.
String? validateBalanceUssd(String text) {
  final String value = text.trim();
  if (value.isEmpty || RegExp(r'^[*#0-9]{2,20}$').hasMatch(value)) return null;
  return 'Only digits, * and #, e.g. *400#';
}

String? validateTestNumber(String text) {
  final String value = text.trim();
  if (value.length < 7) return 'Enter a mobile number';
  if (value.length > 20) return 'That number is too long';
  if (!RegExp(r'^\+?[\d\s-]+$').hasMatch(value)) {
    return 'Digits only, e.g. 98XXXXXXXX';
  }
  return null;
}

String? validateTestBody(String text) {
  final String value = text.trim();
  if (value.isEmpty) return 'Write something to send';
  if (value.length > 320) return 'Keep a test to two SMS (320 characters)';
  return null;
}

/// "about 120 SMS an hour" for a gap in seconds.
String smsPaceHint(String gapText) {
  final num? gap = num.tryParse(gapText.trim());
  if (gap == null || gap < 5 || gap > 300) return '5 to 300 seconds';
  return 'about ${(3600 / gap).floor()} SMS an hour';
}

const String kSmsPacingHelp =
    'Operators block a SIM that sends many SMS quickly; 30 seconds or more is '
    'safer for a prepaid SIM. A long SMS waits the same gap between its parts. '
    'When the network refuses an SMS, the SIM stops for the pause time and '
    'retries later (0 turns the pause off).';

/// The operator refused the send: CMS 38/41/42/47/331/332 or their words, as
/// the board reports them, or the board's own pause notice.
bool isSmsNetworkRefusal(String error) => RegExp(
  r'network out of order|temporary failure|congestion|resources unavailable|'
  r'no network service|network timeout|network refused|'
  r'CMS ERROR:\s*(38|41|42|47|331|332)\b',
  caseSensitive: false,
).hasMatch(error);

String smsNetworkRefusalHelp(int pauseMin) =>
    'The mobile network refused the SMS. The SIM and its balance are fine: the '
    'operator usually does this to a SIM that sends many SMS quickly. The SIM '
    'pauses for ${pauseMin > 0 ? '$pauseMin min' : 'a while'} and messages '
    'wait in the queue. If it lasts for hours, call the operator (Ncell 9005) '
    'and ask them to lift the SMS block, and raise the gap under SIM settings.';
