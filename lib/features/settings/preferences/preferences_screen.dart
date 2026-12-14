// Settings -> Preferences (owner only).
//
// Port of the web console's `org-preferences-form.tsx`: the class
// cancellation window, the language of automatic messages, and whether
// memberships can be frozen. Gated by `StaffCapability.manageOrgProfile`; the
// RPC enforces owner-only on its own.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/validation/org_preferences.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/docked_action.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/settings/preferences/preferences_providers.dart';

class PreferencesScreen extends ConsumerWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<OrgPreferences?> prefs = ref.watch(orgPreferencesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Preferences')),
      body: AsyncValueView<OrgPreferences?>(
        skeleton: const SkeletonBlocks(count: 5),
        value: prefs,
        onRetry: () => ref.invalidate(orgPreferencesProvider),
        isEmpty: (OrgPreferences? p) => p == null,
        emptyMessage: "Could not find this gym's settings.",
        data: (OrgPreferences? p) => _PreferencesForm(initial: p!),
      ),
    );
  }
}

class _PreferencesForm extends ConsumerStatefulWidget {
  const _PreferencesForm({required this.initial});

  final OrgPreferences initial;

  @override
  ConsumerState<_PreferencesForm> createState() => _PreferencesFormState();
}

class _PreferencesFormState extends ConsumerState<_PreferencesForm> {
  late final TextEditingController _window;
  late String _locale;
  late bool _freezeEnabled;
  Map<PreferencesField, String> _errors = <PreferencesField, String>{};
  late bool _trackCheckOut;

  @override
  void initState() {
    super.initState();
    _window = TextEditingController(
      text: widget.initial.cancellationWindowMinutes.toString(),
    );
    _trackCheckOut = widget.initial.trackCheckOut;
    _locale = widget.initial.notificationLocale;
    _freezeEnabled = widget.initial.freezeEnabled;
  }

  @override
  void dispose() {
    _window.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final PreferencesValidation result = validatePreferences(
      cancellationWindow: _window.text,
      trackCheckOut: _trackCheckOut,
      notificationLocale: _locale,
      freezeEnabled: _freezeEnabled,
    );
    setState(() => _errors = result.errors);
    if (!result.isValid) return;

    final AppFailure? failure = await ref
        .read(preferencesSaveProvider.notifier)
        .save(result.values!);
    if (!mounted) return;
    if (failure == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Preferences saved.')));
    } else {
      showFailureSnackBar(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool saving = ref.watch(preferencesSaveProvider);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      bottomNavigationBar: DockedAction(
        label: saving ? 'Saving…' : 'Save preferences',
        icon: Icons.check,
        onPressed: saving ? null : () => unawaited(_save()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Brand.spaceMd),
        children: <Widget>[
          Text('Classes', style: theme.textTheme.titleSmall),
          const SizedBox(height: Brand.spaceMd),
          TextField(
            key: const ValueKey<String>('preferences-cancellation-window'),
            controller: _window,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Cancellation window (minutes)',
              helperText:
                  'Bookings cannot be cancelled this close to the class start. 0 to $kMaxCancellationWindowMinutes.',
              helperMaxLines: 3,
              errorText: _errors[PreferencesField.cancellationWindow],
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: Brand.spaceLg),
          const Divider(),
          const SizedBox(height: Brand.spaceSm),
          Text('Attendance', style: theme.textTheme.titleSmall),
          SwitchListTile(
            key: const ValueKey<String>('preferences-track-check-out'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Record when members leave (check-out)'),
            // The console's wording, word for word.
            subtitle: const Text(
              'Turn this on only if your gym has a way to check people out, '
              'such as an exit reader. While it is off, the Check out button, '
              'the \u201cIn the gym now\u201d list, and the Out and Duration '
              'columns are hidden, because without check-outs everyone who '
              'came in would look like they never left. Visits are still '
              'recorded either way.',
            ),
            value: _trackCheckOut,
            onChanged: saving
                ? null
                : (bool v) => setState(() => _trackCheckOut = v),
          ),
          const SizedBox(height: Brand.spaceLg),
          const Divider(),
          const SizedBox(height: Brand.spaceSm),
          Text('Messages', style: theme.textTheme.titleSmall),
          const SizedBox(height: Brand.spaceMd),
          DropdownButtonFormField<String>(
            key: const ValueKey<String>('preferences-locale'),
            initialValue: _locale,
            decoration: InputDecoration(
              labelText: 'Notification language',
              errorText: _errors[PreferencesField.notificationLocale],
              border: const OutlineInputBorder(),
            ),
            items: <DropdownMenuItem<String>>[
              for (final String l in kNotificationLocales)
                DropdownMenuItem<String>(
                  value: l,
                  child: Text(notificationLocaleLabel(l)),
                ),
            ],
            onChanged: saving
                ? null
                : (String? v) => setState(() => _locale = v ?? _locale),
          ),
          const SizedBox(height: Brand.spaceLg),
          const Divider(),
          const SizedBox(height: Brand.spaceSm),
          Text('Memberships', style: theme.textTheme.titleSmall),
          SwitchListTile(
            key: const ValueKey<String>('preferences-freeze-enabled'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow freezing memberships'),
            // The console's wording, word for word.
            subtitle: const Text(
              'A freeze pauses a membership for 7 days and adds those days to '
              'its end date. Turn this off to remove the Freeze button. '
              'Freezes already running still end on their resume date.',
            ),
            value: _freezeEnabled,
            onChanged: saving
                ? null
                : (bool v) => setState(() => _freezeEnabled = v),
          ),
        ],
      ),
    );
  }
}
