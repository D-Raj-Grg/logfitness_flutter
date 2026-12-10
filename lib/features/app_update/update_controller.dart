// Whether there is a newer version in the App Store, and when it was last
// mentioned. Nothing here downloads or installs anything; the App Store does.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:logfitness_flutter/data/app_update/store_lookup.dart';

/// False on Android (nowhere to check) and under `flutter test`.
final updateCheckEnabledProvider = Provider<bool>(
  (ref) =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS &&
      !Platform.environment.containsKey('FLUTTER_TEST'),
);

/// The installed version, e.g. `2.0.0`. Null when the phone will not say.
final appVersionProvider = FutureProvider<String?>((ref) async {
  try {
    return (await PackageInfo.fromPlatform()).version;
  } catch (_) {
    return null;
  }
});

final storeVersionReaderProvider = Provider<Future<String?> Function()>(
  (ref) => fetchStoreVersion,
);

/// Opens the app's App Store page. False when nothing would open it.
final openAppStoreProvider = Provider<Future<bool> Function()>(
  (ref) =>
      () => launchUrl(
        Uri.parse(appStoreUrl),
        mode: LaunchMode.externalApplication,
      ).catchError((Object _) => false),
);

final updateClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// How long an answer stands before the app asks again by itself.
const Duration updateRecheckAfter = Duration(hours: 1);

@immutable
class UpdateState {
  const UpdateState({
    this.installed,
    this.latest,
    this.checking = false,
    this.failed = false,
  });

  final String? installed;

  /// The App Store's version, once a check has succeeded.
  final String? latest;
  final bool checking;

  /// The last check learned nothing.
  final bool failed;

  bool get available =>
      installed != null &&
      latest != null &&
      isNewerVersion(latest!, installed!);
}

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

class UpdateController extends Notifier<UpdateState> {
  DateTime? _checkedAt;
  Future<void>? _inFlight;

  @override
  UpdateState build() => const UpdateState();

  /// [manual] asks even if an answer is still fresh.
  Future<void> check({bool manual = false}) {
    if (!ref.read(updateCheckEnabledProvider)) return Future<void>.value();
    final DateTime now = ref.read(updateClockProvider)();
    final DateTime? last = _checkedAt;
    if (!manual && last != null && now.difference(last) < updateRecheckAfter) {
      return Future<void>.value();
    }
    return _inFlight ??= _check(now).whenComplete(() => _inFlight = null);
  }

  Future<void> _check(DateTime now) async {
    final UpdateState before = state;
    state = UpdateState(
      installed: before.installed,
      latest: before.latest,
      checking: true,
    );
    String? installed;
    String? latest;
    try {
      installed = await ref.read(appVersionProvider.future);
      if (installed != null) {
        latest = await ref.read(storeVersionReaderProvider)();
      }
    } catch (_) {
      latest = null;
    }
    if (!ref.mounted) return;
    if (latest != null) _checkedAt = now;
    state = UpdateState(
      installed: installed ?? before.installed,
      latest: latest ?? before.latest,
      failed: latest == null,
    );
  }
}

const String updatePromptKey = 'app_update_prompted';

String _promptStamp(String version, DateTime now) =>
    '$version ${now.year}-${now.month}-${now.day}';

/// True at most once per calendar day for each [version], recording that it
/// was.
Future<bool> claimUpdatePrompt(String version, DateTime now) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final String stamp = _promptStamp(version, now);
  if (prefs.getString(updatePromptKey) == stamp) return false;
  return prefs.setString(updatePromptKey, stamp);
}
