// How the Phone screen writes numbers, names and times.
//
// Dart twin of `logfitness_saas/lib/phone/format.ts`. Stored numbers are
// already normalised by the database (`normalise_msisdn`: 98XXXXXXXX); anything
// else -- a short code, an operator's sender name -- is shown as it came.
//
// `normaliseMsisdn` is the same function as the database's, not a looser one:
// a number the app accepted and Postgres refused would cost the desk a round
// trip and a sentence they could have had before it.
import 'package:intl/intl.dart';

import 'package:logfitness_flutter/domain/format/dates.dart';

final RegExp _nepaliMobile = RegExp(r'^9\d{9}$');

/// Whether [value] is a Nepali mobile as stored: ten digits starting 9.
bool isNepaliMobile(String? value) =>
    value != null && _nepaliMobile.hasMatch(value);

/// A Nepali mobile as ten digits starting 9, or null.
///
/// The twin of `public.normalise_msisdn`: every non-digit goes, then 00977 (or
/// 977, when more than ten digits remain) is stripped. Numbers are typed by
/// hand, so this is how "98123 45678", "+977 9812345678" and "9812345678" come
/// out equal.
String? normaliseMsisdn(String? value) {
  if (value == null || value.isEmpty) return null;
  String digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('00977')) {
    digits = digits.substring(5);
  } else if (digits.startsWith('977') && digits.length > 10) {
    digits = digits.substring(3);
  }
  return _nepaliMobile.hasMatch(digits) ? digits : null;
}

/// 9841234567 -> 9841-234-567.
String formatMsisdn(String? value) {
  if (value == null || value.isEmpty) return 'Unknown number';
  if (!isNepaliMobile(value)) return value;
  return '${value.substring(0, 4)}-${value.substring(4, 7)}-${value.substring(7)}';
}

/// Two letters for the avatar: the first and last word's. A number gets a hash.
String nameInitials(String? name) {
  final List<String> words = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((String word) => word.isNotEmpty)
      .toList(growable: false);
  if (words.isEmpty) return '#';
  final String first = String.fromCharCodes(<int>[words.first.runes.first]);
  final String last = words.length > 1
      ? String.fromCharCodes(<int>[words.last.runes.first])
      : '';
  return (first + last).toUpperCase();
}

/// A call's length from its ring times: "12 s", "1 min 5 s". Null when it
/// never ended.
String? callDuration(DateTime startedAt, DateTime? endedAt) {
  if (endedAt == null) return null;
  final int seconds = endedAt.difference(startedAt).inMilliseconds < 0
      ? 0
      : (endedAt.difference(startedAt).inMilliseconds / 1000).round();
  if (seconds < 60) return '$seconds s';
  final int minutes = seconds ~/ 60;
  final int rest = seconds % 60;
  return rest > 0 ? '$minutes min $rest s' : '$minutes min';
}

/// The calendar day an instant belongs to at the gym, for telling two
/// messages apart by day. Not for display; [phoneDayLabel] is.
String phoneDayKey(DateTime value) {
  final DateTime wall = orgWallClock(value);
  return DateFormat('yyyy-MM-dd', 'en_US').format(wall);
}

/// "Today", "Yesterday", or "Fri, 04 Dec 2026" -- the thread's day separators.
String phoneDayLabel(DateTime value, DateTime now) {
  final String key = phoneDayKey(value);
  if (key == phoneDayKey(now)) return 'Today';
  if (key == phoneDayKey(now.subtract(const Duration(days: 1)))) {
    return 'Yesterday';
  }
  return DateFormat('EEE, dd MMM yyyy', 'en_US').format(orgWallClock(value));
}

/// The conversation list's time: 14:05 today, "Yesterday", a weekday this
/// week, else "04 Dec".
String phoneListTime(DateTime value, DateTime now) {
  final String key = phoneDayKey(value);
  if (key == phoneDayKey(now)) return formatTime(value);
  if (key == phoneDayKey(now.subtract(const Duration(days: 1)))) {
    return 'Yesterday';
  }
  if (now.difference(value) < const Duration(days: 6)) {
    return DateFormat('EEE', 'en_US').format(orgWallClock(value));
  }
  return DateFormat('dd MMM', 'en_US').format(orgWallClock(value));
}
