// What the Preferences screen will and will not accept, decided without a
// widget. Mirrors `orgPreferencesSchema` in
// `logfitness_saas/lib/validation/orgs.ts`; `set_org_setting` (migration
// `20261007100000_set_org_setting.sql`) is the second layer behind it.

/// Used by `class_cancellation_window_minutes()` in SQL when the key is unset.
const int kDefaultCancellationWindowMinutes = 120;

/// Seven days. The RPC's ceiling.
const int kMaxCancellationWindowMinutes = 10080;

const List<String> kNotificationLocales = <String>['en', 'ne'];

String notificationLocaleLabel(String locale) =>
    locale == 'ne' ? 'Nepali' : 'English';

/// Does this gym record check-OUT? Off unless the owner turned it on: a gym
/// with no exit reader never records one, so a Check out button, an "In the
/// gym now" list and an Out column would only show a roster that never
/// empties. A gym that has never saved the setting has no `track_check_out`
/// key, and that reads as OFF -- only a stored `true` turns it on, and a
/// malformed value does not.
///
/// The Dart counterpart of the console's `getTrackCheckOut`
/// (`logfitness_saas/lib/db/orgs.ts`). It only decides what the desk is shown:
/// visits are recorded either way, and staff clock-out (their own shifts) is a
/// separate feature this does not touch.
bool trackCheckOutFromSettings(Object? settings) {
  if (settings is Map<String, dynamic>) {
    return settings['track_check_out'] == true;
  }
  return false;
}

enum PreferencesField { cancellationWindow, notificationLocale }

/// May the desk freeze memberships? On unless the owner turned it off: a gym
/// that has never saved the setting has no `freeze_enabled` key, and that must
/// read as ON, exactly as `freeze_membership` and `membership_freeze_allowance`
/// read it (`20261209120000_freeze_seven_days.sql`). Only a stored `false`
/// turns it off -- a malformed value does not.
///
/// The Dart counterpart of the console's `getFreezeEnabled`
/// (`logfitness_saas/lib/db/orgs.ts`). The RPC refuses on its own when it is
/// off; this only decides whether a Freeze button is offered.
bool freezeEnabledFromSettings(Object? settings) {
  if (settings is Map<String, dynamic>) {
    return settings['freeze_enabled'] != false;
  }
  return true;
}

class OrgPreferences {
  const OrgPreferences({
    required this.cancellationWindowMinutes,
    required this.trackCheckOut,
    required this.notificationLocale,
    required this.freezeEnabled,
  });

  final int cancellationWindowMinutes;

  /// `track_check_out`, off when absent. See [trackCheckOutFromSettings].
  ///
  /// Required rather than defaulted: a caller that forgot it would save "off"
  /// over an owner's "on" without a word. [fromSettings] is where "absent
  /// means off" lives.
  final bool trackCheckOut;
  final String notificationLocale;

  /// `freeze_enabled`, on when absent. See [freezeEnabledFromSettings].
  ///
  /// Required rather than defaulted to on: a caller that forgot it would save
  /// "on" over an owner's "off" without a word. [fromSettings] is where
  /// "absent means on" lives.
  final bool freezeEnabled;

  /// Reads `orgs.settings`, falling back to the same defaults SQL uses when a
  /// key is missing or holds something unusable.
  factory OrgPreferences.fromSettings(Object? settings) {
    final Map<String, dynamic> bag = settings is Map<String, dynamic>
        ? settings
        : const <String, dynamic>{};
    final Object? window = bag['class_cancellation_window_minutes'];
    final Object? locale = bag['notification_locale'];
    return OrgPreferences(
      cancellationWindowMinutes: window is int && window >= 0
          ? window
          : kDefaultCancellationWindowMinutes,
      trackCheckOut: trackCheckOutFromSettings(settings),
      notificationLocale:
          locale is String && kNotificationLocales.contains(locale)
          ? locale
          : 'en',
      freezeEnabled: freezeEnabledFromSettings(settings),
    );
  }
}

class PreferencesValidation {
  const PreferencesValidation({required this.errors, this.values});

  final Map<PreferencesField, String> errors;
  final OrgPreferences? values;

  bool get isValid => errors.isEmpty && values != null;
}

PreferencesValidation validatePreferences({
  required String cancellationWindow,
  required bool trackCheckOut,
  required String notificationLocale,
  required bool freezeEnabled,
}) {
  final Map<PreferencesField, String> errors = <PreferencesField, String>{};

  final String text = cancellationWindow.trim();
  int minutes = 0;
  if (!RegExp(r'^\d+$').hasMatch(text)) {
    errors[PreferencesField.cancellationWindow] =
        'Enter a whole number of minutes.';
  } else {
    // Longer than 6 digits cannot be in range; avoids int overflow on paste.
    final int? parsed = text.length > 6 ? null : int.tryParse(text);
    if (parsed == null || parsed > kMaxCancellationWindowMinutes) {
      errors[PreferencesField.cancellationWindow] =
          'Use at most $kMaxCancellationWindowMinutes minutes (7 days).';
    } else {
      minutes = parsed;
    }
  }

  if (!kNotificationLocales.contains(notificationLocale)) {
    errors[PreferencesField.notificationLocale] = 'Choose a language.';
  }

  return PreferencesValidation(
    errors: errors,
    values: errors.isEmpty
        ? OrgPreferences(
            cancellationWindowMinutes: minutes,
            trackCheckOut: trackCheckOut,
            notificationLocale: notificationLocale,
            freezeEnabled: freezeEnabled,
          )
        : null,
  );
}
