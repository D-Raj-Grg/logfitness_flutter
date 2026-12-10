import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/validation/org_preferences.dart';

void main() {
  PreferencesValidation v(String w, [String l = 'en', bool out = false]) =>
      validatePreferences(
        cancellationWindow: w,
        trackCheckOut: out,
        notificationLocale: l,
        freezeEnabled: true,
      );

  test('accepts bounds 0 and 10080, trims', () {
    expect(v('0').values!.cancellationWindowMinutes, 0);
    expect(v(' 10080 ').values!.cancellationWindowMinutes, 10080);
    expect(v('90', 'ne').values!.notificationLocale, 'ne');
  });

  test('rejects out of range, blanks, fractions, negatives, huge', () {
    for (final String bad in <String>[
      '10081',
      '',
      '1.5',
      '-1',
      'abc',
      '99999999999999999999',
    ]) {
      final PreferencesValidation r = v(bad);
      expect(r.isValid, isFalse, reason: bad);
      expect(r.errors.containsKey(PreferencesField.cancellationWindow), isTrue);
    }
  });

  test('rejects unknown locale', () {
    expect(
      v('60', 'fr').errors.containsKey(PreferencesField.notificationLocale),
      isTrue,
    );
  });

  test('fromSettings applies defaults and ignores junk', () {
    final OrgPreferences d = OrgPreferences.fromSettings(<String, dynamic>{});
    expect(d.cancellationWindowMinutes, kDefaultCancellationWindowMinutes);
    expect(d.notificationLocale, 'en');
    final OrgPreferences j = OrgPreferences.fromSettings(<String, dynamic>{
      'class_cancellation_window_minutes': -5,
      'notification_locale': 'fr',
    });
    expect(j.cancellationWindowMinutes, kDefaultCancellationWindowMinutes);
    expect(j.notificationLocale, 'en');
    final OrgPreferences ok = OrgPreferences.fromSettings(<String, dynamic>{
      'class_cancellation_window_minutes': 30,
      'notification_locale': 'ne',
    });
    expect(ok.cancellationWindowMinutes, 30);
    expect(ok.notificationLocale, 'ne');
    expect(OrgPreferences.fromSettings(null).notificationLocale, 'en');
  });

  group('track_check_out', () {
    test('a gym that never saved the setting has it OFF', () {
      expect(trackCheckOutFromSettings(<String, dynamic>{}), isFalse);
      expect(trackCheckOutFromSettings(null), isFalse);
      expect(
        OrgPreferences.fromSettings(<String, dynamic>{}).trackCheckOut,
        isFalse,
      );
    });

    test('only a stored true turns it on', () {
      expect(
        trackCheckOutFromSettings(<String, dynamic>{'track_check_out': true}),
        isTrue,
      );
      // The console reads `=== true`: a string, a number or a null is not on.
      for (final Object? junk in <Object?>['true', 1, 'on', null, <int>[]]) {
        expect(
          trackCheckOutFromSettings(<String, dynamic>{'track_check_out': junk}),
          isFalse,
          reason: '$junk',
        );
      }
      expect(
        trackCheckOutFromSettings(<String, dynamic>{'track_check_out': false}),
        isFalse,
      );
    });

    test('the other settings do not decide it', () {
      final OrgPreferences p = OrgPreferences.fromSettings(<String, dynamic>{
        'class_cancellation_window_minutes': 30,
        'notification_locale': 'ne',
      });
      expect(p.trackCheckOut, isFalse);
      expect(p.cancellationWindowMinutes, 30);
    });

    test('validation carries the owner\'s choice through unchanged', () {
      expect(v('60', 'en', true).values!.trackCheckOut, isTrue);
      expect(v('60', 'en', false).values!.trackCheckOut, isFalse);
    });
  });

  group('freeze_enabled', () {
    test('missing key means ON', () {
      // A gym that never saved the setting keeps today's behaviour.
      expect(freezeEnabledFromSettings(<String, dynamic>{}), isTrue);
      expect(freezeEnabledFromSettings(null), isTrue);
      expect(
        OrgPreferences.fromSettings(<String, dynamic>{}).freezeEnabled,
        isTrue,
      );
    });

    test('only a stored false turns it off', () {
      expect(
        freezeEnabledFromSettings(<String, dynamic>{'freeze_enabled': false}),
        isFalse,
      );
      expect(
        freezeEnabledFromSettings(<String, dynamic>{'freeze_enabled': true}),
        isTrue,
      );
      // Junk is not "off": the RPC reads `= 'false'::jsonb` and nothing else.
      for (final Object? junk in <Object?>['false', 0, null, 'no']) {
        expect(
          freezeEnabledFromSettings(<String, dynamic>{'freeze_enabled': junk}),
          isTrue,
          reason: '$junk',
        );
      }
    });

    test('rides through validation unchanged', () {
      expect(
        validatePreferences(
          cancellationWindow: '60',
          trackCheckOut: false,
          notificationLocale: 'en',
          freezeEnabled: false,
        ).values!.freezeEnabled,
        isFalse,
      );
      expect(v('60').values!.freezeEnabled, isTrue);
    });
  });
}
