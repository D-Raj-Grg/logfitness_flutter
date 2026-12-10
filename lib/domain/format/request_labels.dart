// The small labels the member-requests screens share with the console, kept
// verbatim: `relativeTimeLabel` (`logfitness_saas/lib/relative-time.ts`),
// `cardLabel` (`lib/cards/card-no.ts`) and the request page's `expiryLabel`
// (`app/(app)/members/requests/page.tsx`). A copy that drifts from the
// console reads as a different product at the same counter.

/// "just now", "5 min ago", "3 hours ago", "yesterday", "12 days ago"; null
/// past a month, where the caller falls back to a date.
String? relativeTimeLabel(DateTime value, {DateTime? now}) {
  final int diffMs = (now ?? DateTime.now()).difference(value).inMilliseconds;
  final int minutes = (diffMs / 60000).round();
  if (minutes < 1) return 'just now';
  if (minutes < 60) return '$minutes min ago';
  final int hours = (minutes / 60).round();
  if (hours < 24) return hours == 1 ? '1 hour ago' : '$hours hours ago';
  final int days = (hours / 24).round();
  if (days < 31) return days == 1 ? 'yesterday' : '$days days ago';
  return null;
}

/// What is printed on a stock card: "NO. 0004".
String cardLabel(int cardNo, {String prefix = 'NO.'}) {
  final String number = cardNo.toString().padLeft(4, '0');
  final String p = prefix.trim();
  return p.isEmpty ? number : '$p $number';
}

/// "expired 3 days ago" / "expires today" / "12 days left", from the view's
/// `days_to_expiry` (org's today -- never recomputed from the device clock).
String? expiryLabel(int? days) {
  if (days == null) return null;
  if (days < 0) {
    return days == -1 ? 'expired yesterday' : 'expired ${-days} days ago';
  }
  if (days == 0) return 'expires today';
  return days == 1 ? '1 day left' : '$days days left';
}

/// Whether the phone typed on the balance page earns its own line: only when
/// it is not the one on the record. Digits only on both sides, so
/// "+977 98..." equals "98...".
bool showTypedPhone({String? typed, String? onRecord}) {
  if (typed == null || typed.isEmpty) return false;
  final String typedDigits = typed.replaceAll(RegExp('[^0-9]'), '');
  final String recordDigits = (onRecord ?? '').replaceAll(RegExp('[^0-9]'), '');
  return !(recordDigits.isNotEmpty && recordDigits.endsWith(typedDigits));
}
