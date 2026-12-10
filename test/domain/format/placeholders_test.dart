// Dropping a `{{token}}` into text so it never glues onto a word.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/format/placeholders.dart';

void main() {
  test('into empty text: the token alone', () {
    final r = insertPlaceholder('', '{{pin}}');
    expect(r.text, '{{pin}}');
    expect(r.cursor, 7);
  });

  test('appended to a word: a space goes before it', () {
    final r = insertPlaceholder('PIN', '{{pin}}');
    expect(r.text, 'PIN {{pin}}');
    expect(r.cursor, 11);
  });

  test('after a space already there: no second space', () {
    expect(insertPlaceholder('PIN ', '{{pin}}').text, 'PIN {{pin}}');
  });

  test('in the middle of a word: a space on each side', () {
    final r = insertPlaceholder('abcd', '{{pin}}', start: 2);
    expect(r.text, 'ab {{pin}} cd');
    // After the token and the space that follows it.
    expect(r.cursor, 11);
  });

  test('before an existing space: no extra trailing space', () {
    expect(
      insertPlaceholder('ab cd', '{{pin}}', start: 2).text,
      'ab {{pin}} cd',
    );
  });

  test('over a selection: replaces it, as the console does', () {
    // The `.` that followed is not whitespace, so the token gets a space before
    // it too -- exactly `insertPlaceholder` in the console.
    expect(
      insertPlaceholder('PIN xxxx.', '{{pin}}', start: 4, end: 8).text,
      'PIN {{pin}} .',
    );
  });

  test('a stale selection is clamped rather than thrown on', () {
    expect(
      insertPlaceholder('ab', '{{pin}}', start: 99, end: 120).text,
      'ab {{pin}}',
    );
  });
}
