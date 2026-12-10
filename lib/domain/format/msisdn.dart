// A Nepali mobile number, reduced to the one spelling the database stores.
//
// The Dart twin of `normaliseMsisdn` in `logfitness_saas/lib/phone/format.ts`,
// which is itself the TypeScript twin of `public.normalise_msisdn`. Numbers are
// typed by hand at a counter, so "98123 45678", "+977 9812345678" and
// "9812345678" are the same person and have to compare equal -- the visitor
// log's app-booking hints ("Matches member M00094", "Visited before") are
// built on exactly that comparison, and a number that looked different would
// quietly hide a match.

final RegExp _nepaliMobile = RegExp(r'^9\d{9}$');

/// A Nepali mobile as ten digits starting 9, or `null`.
///
/// Every non-digit goes, then `00977` (or `977`, when more than ten digits
/// remain) is stripped. Anything that is not a ten-digit mobile afterwards --
/// a landline, a short code -- is `null`, never a best guess.
String? normaliseMsisdn(String? value) {
  if (value == null || value.isEmpty) {
    return null;
  }
  var digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('00977')) {
    digits = digits.substring(5);
  } else if (digits.startsWith('977') && digits.length > 10) {
    digits = digits.substring(3);
  }
  return _nepaliMobile.hasMatch(digits) ? digits : null;
}
