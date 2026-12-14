import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_validation.dart';

void main() {
  test('number fields use the console\'s messages', () {
    expect(validateDailyLimit('0').error, 'At least 1');
    expect(validateDailyLimit('2001').error, 'At most 2000 a day');
    expect(validateDailyLimit('').error, 'Enter a number');
    expect(validateDailyLimit('1.5').error, 'Whole numbers only');
    expect(validateDailyLimit(' 300 ').value, 300);
    expect(validateSendGap('4').error, 'At least 5 seconds');
    expect(validateSendGap('301').error, 'At most 300 seconds');
    expect(validateNetworkPause('-1').error, '0 turns it off');
    expect(validateNetworkPause('241').error, 'At most 240 minutes');
    expect(validateNetworkPause('0').value, 0);
    expect(validateRetryMax('11').error, 'At most 10 tries');
    expect(validateRetryMax('0').error, 'At least 1 try');
    expect(validateGiveUpHours('73').error, 'At most 72 hours');
    expect(validateGiveUpHours('x').error, 'Enter a number of hours');
  });

  test('balance code: blank clears, otherwise digits, * and #', () {
    expect(validateBalanceUssd(''), isNull);
    expect(validateBalanceUssd('*400#'), isNull);
    for (final String bad in <String>['*', 'abc', '*400# 1', '1' * 21]) {
      expect(validateBalanceUssd(bad), 'Only digits, * and #, e.g. *400#');
    }
  });

  test('test SMS number and message', () {
    expect(validateTestNumber('98123'), 'Enter a mobile number');
    expect(validateTestNumber('9' * 21), 'That number is too long');
    expect(validateTestNumber('98123abcde'), 'Digits only, e.g. 98XXXXXXXX');
    expect(validateTestNumber('+977 981-2345678'), isNull);
    expect(validateTestBody('  '), 'Write something to send');
    expect(
      validateTestBody('a' * 321),
      'Keep a test to two SMS (320 characters)',
    );
    expect(validateTestBody('a' * 320), isNull);
  });

  test('pace and network refusals', () {
    expect(smsPaceHint('30'), 'about 120 SMS an hour');
    expect(smsPaceHint('4'), '5 to 300 seconds');
    expect(isSmsNetworkRefusal('+CMS ERROR: 38'), isTrue);
    expect(isSmsNetworkRefusal('Network out of order'), isTrue);
    expect(isSmsNetworkRefusal('+CMS ERROR: 380'), isFalse);
    expect(isSmsNetworkRefusal('SIM not inserted'), isFalse);
    expect(smsNetworkRefusalHelp(0), contains('pauses for a while'));
    expect(smsNetworkRefusalHelp(30), contains('pauses for 30 min'));
  });
}
