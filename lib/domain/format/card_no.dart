// Printed card numbers. A gym prints "NO. 0004" on each RFID card; the number
// is how the desk finds and hands out a card without scanning it.
//
// These mirror the console's `logfitness_saas/lib/cards/card-no.ts`, which in
// turn mirrors `public.parse_card_no` / `public.format_card_no` in the
// database (`20261108100000_card_stock.sql`). Three implementations of one
// rule is the cost of a number the desk types freehand, and the way to keep it
// cheap is to keep them identical: "4", "04", "0004" and "NO. 0004" must all
// mean card 4 on every surface, or the same words find a different card
// depending on which screen they were typed into.

/// The lowest and highest number a card can carry. The column's own check.
const int kCardNoMin = 1;
const int kCardNoMax = 9999;

/// What the desk is told for a number outside the printable range. Verbatim
/// from the console's `CARD_NO_MESSAGE`.
const String kCardNoMessage = 'Enter the number printed on the card (1–9999)';

/// "NO. 0004", "0004", "04", "4" -> 4. Null when there is no usable number.
int? parseCardNo(String? text) {
  final String digits = (text ?? '').replaceAll(RegExp('[^0-9]'), '');
  if (digits.isEmpty || digits.length > 4) {
    return null;
  }
  final int? n = int.tryParse(digits);
  if (n == null || n < kCardNoMin || n > kCardNoMax) {
    return null;
  }
  return n;
}

/// 4 -> "0004".
String formatCardNo(int n) => n.toString().padLeft(4, '0');

/// What is printed on the card: "NO. 0004". An empty prefix gives "0004".
String cardLabel(int n, {String prefix = 'NO.'}) {
  final String p = prefix.trim();
  return p.isEmpty ? formatCardNo(n) : '$p ${formatCardNo(n)}';
}

/// The extra `or()` clause that makes a member search find the holder of a
/// card: a short run of digits ("4", "0004", "no. 4") is also a printed
/// number. Empty for anything that is not one, so a phone prefix or a name
/// adds nothing. Mirrors `cardNoClause` in the console's `lib/db/members.ts`;
/// the leading comma is part of the clause, so it appends straight onto an
/// existing expression.
String cardNoSearchClause(String term) {
  if (!RegExp(
    r'^(no\.?\s*)?\d{1,4}$',
    caseSensitive: false,
  ).hasMatch(term.trim())) {
    return '';
  }
  final int? n = parseCardNo(term);
  return n == null ? '' : ',card_no.eq.$n';
}
