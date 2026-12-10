// What a typed phone number must look like before the visitor and member forms
// will save it.
//
// Stricter than the console's `phoneSchema` (`lib/validation/members.ts`: 5 to
// 32 characters, digits, spaces, `+` and `-`), by owner decision 2026-12-10:
// at least seven digits, and a Nepali mobile must be a whole one. Landlines
// and foreign numbers only need the seven.
import 'package:logfitness_flutter/domain/format/msisdn.dart';

const String kShortMobileMessage = 'Check the number: a mobile has 10 digits.';
const String kShortPhoneMessage =
    'Check the number: it needs at least 7 digits.';
const String kPhoneCharactersMessage =
    'Use digits only, with spaces, + or - if you need them.';

final RegExp _consolePhone = RegExp(r'^[+\d][\d\s-]*$');
final RegExp _nonDigit = RegExp(r'[^0-9]');

/// The field error for [value], or `null` when it may be saved.
String? phoneNumberError(String? value) {
  final String typed = value?.trim() ?? '';
  if (typed.isEmpty) return 'A phone number is required.';
  if (typed.length > 30) return 'That phone number is too long.';
  if (!_consolePhone.hasMatch(typed)) return kPhoneCharactersMessage;

  final String digits = typed.replaceAll(_nonDigit, '');
  final bool mobile = _looksLikeNepaliMobile(typed, digits);
  if (mobile && normaliseMsisdn(typed) == null) return kShortMobileMessage;
  if (digits.length < 7) return kShortPhoneMessage;
  return null;
}

/// Starts with 9, with or without Nepal's country code in front. A `+` number
/// from another country is not judged as a Nepali mobile.
bool _looksLikeNepaliMobile(String typed, String digits) {
  if (digits.startsWith('00977')) return digits.substring(5).startsWith('9');
  if (typed.startsWith('+')) {
    return digits.startsWith('977') && digits.substring(3).startsWith('9');
  }
  if (digits.startsWith('977') && digits.length > 10) {
    return digits.substring(3).startsWith('9');
  }
  return digits.startsWith('9');
}
