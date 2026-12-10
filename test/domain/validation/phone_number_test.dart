import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/validation/phone_number.dart';

void main() {
  test('whole mobiles pass, however they are spelled', () {
    for (final String phone in <String>[
      '9812345678',
      '98123 45678',
      '+977 981-234-5678',
      '9779812345678',
      '009779812345678',
    ]) {
      expect(phoneNumberError(phone), isNull, reason: phone);
    }
  });

  test('a mobile that is not ten digits is refused', () {
    for (final String phone in <String>[
      '98123',
      '981234567',
      '98123456789',
      '+977 981234567',
      '977981234567',
    ]) {
      expect(phoneNumberError(phone), kShortMobileMessage, reason: phone);
    }
  });

  test('landlines and foreign numbers need seven digits', () {
    expect(phoneNumberError('01-4412345'), isNull);
    expect(phoneNumberError('4412345'), isNull);
    expect(phoneNumberError('+977 1 4412345'), isNull);
    expect(phoneNumberError('+91 98765 43210'), isNull);
    expect(phoneNumberError('441234'), kShortPhoneMessage);
  });

  test('blank and non-numbers are refused', () {
    expect(phoneNumberError('  '), isNotNull);
    expect(phoneNumberError('(01) 4412345'), kPhoneCharactersMessage);
    expect(phoneNumberError('call me'), kPhoneCharactersMessage);
  });
}
