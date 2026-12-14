// "42 / 1000 · 1 SMS (Nepali)" -- how long a message is and what it will cost.
//
// The console's `SmsCounter`. Segments rather than characters are what turn
// into money, so the segment count sits beside the characters; "(Nepali)" is
// the explanation for why 80 characters just became two messages (it matches
// `member_message_sheet.dart`, which says the same thing in the same words).
// The count is `smsSegments`, the one calculator the app's other message
// screens use, so the two never quote different prices for one message.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/domain/format/sms_segments.dart';
import 'package:logfitness_flutter/domain/validation/phone_send.dart';

/// The text for [body], and whether it is past the limit.
({String text, bool over}) smsCounterFor(String body) {
  final int chars = body.runes.length;
  final bool over = chars > kPhoneMaxChars;
  if (body.isEmpty) return (text: '0 / $kPhoneMaxChars', over: false);
  final SmsSegments segments = smsSegments(body);
  return (
    text:
        '$chars / $kPhoneMaxChars · ${segments.count} SMS'
        '${segments.unicode ? ' (Nepali)' : ''}',
    over: over,
  );
}

class SmsCounter extends StatelessWidget {
  const SmsCounter({required this.body, super.key});

  final String body;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ({String text, bool over}) counter = smsCounterFor(body);
    return Text(
      counter.text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: counter.over
            ? theme.colorScheme.error
            : theme.colorScheme.onSurfaceVariant,
        fontWeight: counter.over ? FontWeight.w600 : null,
      ),
    );
  }
}
