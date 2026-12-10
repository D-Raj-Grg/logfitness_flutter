// Putting a `{{placeholder}}` into text without gluing it onto a word.
//
// Dart port of `insertPlaceholder` in
// `logfitness_saas/lib/notifications/placeholders.ts`. A token is dropped in
// with a space on each side unless one is already there, because the database
// refuses an invite whose `{{pin}}` touches a letter, a digit or another
// placeholder (`app_invite_pin_ok`) -- and a gym owner tapping the chip should
// not have to know that. Shared by the invite sheet's custom text and the
// template editor's placeholder chips.

/// The text after inserting [token], and where the cursor belongs afterwards.
typedef PlaceholderInsertion = ({String text, int cursor});

final RegExp _endsWithSpace = RegExp(r'\s$');
final RegExp _startsWithSpace = RegExp(r'^\s');

/// Inserts [token] at [start]..[end] of [text]; both default to the end, which
/// is how a chip tapped with no cursor behaves. Out-of-range offsets are
/// clamped, as a text field's selection can be `-1` before it has focus.
PlaceholderInsertion insertPlaceholder(
  String text,
  String token, {
  int? start,
  int? end,
}) {
  final int from = (start ?? text.length).clamp(0, text.length);
  final int to = (end ?? from).clamp(from, text.length);
  final String before = text.substring(0, from);
  final String after = text.substring(to);
  final String lead = before.isEmpty || _endsWithSpace.hasMatch(before)
      ? ''
      : ' ';
  final String trail = after.isEmpty || _startsWithSpace.hasMatch(after)
      ? ''
      : ' ';
  final String inserted = '$lead$token$trail';
  return (
    text: before + inserted + after,
    cursor: before.length + inserted.length,
  );
}
