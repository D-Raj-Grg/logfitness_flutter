// What the Phone screen will and will not send, decided without a widget.
//
// The sentences are the console's, character for character: three of them are
// the ones `phone_send` itself raises (`Enter a Nepali mobile number
// (98XXXXXXXX)`, `Write a message first`, `A message is at most 1000
// characters`), so a desk reading the app and a desk reading the console are
// told the same thing, and a number the database would refuse is refused
// before the round trip rather than after it.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/validation/phone_send.dart';

void main() {
  group('validatePhoneSend', () {
    test(
      'a Nepali mobile and a message is valid, and the number is cleaned',
      () {
        final PhoneSendValidation result = validatePhoneSend(
          to: ' 98123 45678 ',
          body: '  See you at 6.  ',
        );

        expect(result.isValid, isTrue);
        // Spaces and hyphens go (the console's `typedNumber` transform); the
        // database normalises the rest, so +977 is left for it.
        expect(result.to, '9812345678');
        expect(result.body, 'See you at 6.');
      },
    );

    test(
      'a number that is not a Nepali mobile says so, in the database words',
      () {
        // Seven to twenty digits, so the shape rules pass -- it is the number
        // itself `normalise_msisdn` would refuse (a Kathmandu landline).
        final PhoneSendValidation result = validatePhoneSend(
          to: '014412345',
          body: 'Hello',
        );

        expect(result.isValid, isFalse);
        expect(result.toError, 'Enter a Nepali mobile number (98XXXXXXXX)');
        expect(result.bodyError, isNull);
      },
    );

    test(
      '+977 and 00977 prefixes are accepted, as the database accepts them',
      () {
        expect(
          validatePhoneSend(to: '+977 9812345678', body: 'Hi').isValid,
          isTrue,
        );
        expect(
          validatePhoneSend(to: '009779812345678', body: 'Hi').isValid,
          isTrue,
        );
      },
    );

    test('an empty or too-short number asks for a number first', () {
      expect(
        validatePhoneSend(to: '', body: 'Hi').toError,
        'Enter a mobile number',
      );
      expect(
        validatePhoneSend(to: '98123', body: 'Hi').toError,
        'Enter a mobile number',
      );
    });

    test('a number with letters is told digits only', () {
      expect(
        validatePhoneSend(to: '98abc45678', body: 'Hi').toError,
        'Digits only, e.g. 98XXXXXXXX',
      );
    });

    test('a number past twenty characters is too long', () {
      expect(
        validatePhoneSend(to: '9' * 21, body: 'Hi').toError,
        'That number is too long',
      );
    });

    test('an empty or blank message asks for a message first', () {
      expect(
        validatePhoneSend(to: '9812345678', body: '').bodyError,
        'Write a message first',
      );
      expect(
        validatePhoneSend(to: '9812345678', body: '   \n ').bodyError,
        'Write a message first',
      );
    });

    test(
      '1000 characters is the limit, counted as the database counts them',
      () {
        expect(
          validatePhoneSend(to: '9812345678', body: 'a' * 1000).isValid,
          isTrue,
        );
        expect(
          validatePhoneSend(to: '9812345678', body: 'a' * 1001).bodyError,
          'A message is at most 1000 characters',
        );
        // An emoji is one character to the person typing and to `length()` in
        // Postgres, though two UTF-16 units in Dart.
        expect(
          validatePhoneSend(to: '9812345678', body: '😀' * 1000).isValid,
          isTrue,
        );
      },
    );

    test('both fields can be wrong at once', () {
      final PhoneSendValidation result = validatePhoneSend(to: '', body: '');

      expect(result.toError, isNotNull);
      expect(result.bodyError, isNotNull);
      expect(result.isValid, isFalse);
    });
  });

  group('validatePhoneReply', () {
    test('the thread key is not retyped, so only the message is judged', () {
      expect(validatePhoneReply(to: '9812345678', body: 'Hi').isValid, isTrue);
      expect(
        validatePhoneReply(to: '9812345678', body: ' ').bodyError,
        'Write a message first',
      );
      expect(
        validatePhoneReply(to: '9812345678', body: 'a' * 1001).bodyError,
        'A message is at most 1000 characters',
      );
    });

    test('an empty thread key is refused rather than sent', () {
      expect(validatePhoneReply(to: '', body: 'Hi').isValid, isFalse);
    });
  });
}
