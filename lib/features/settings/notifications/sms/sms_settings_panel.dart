// The collapsed "SIM settings": each SIM's switch and pacing, then the gym's
// retry policy, which applies to whichever route is chosen.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/notifications/sms_modem_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_common.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_validation.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

const String _maybeSaved =
    'no reply from the server, so it may have been saved. Check before trying '
    'again.';

/// The retry policy and the gym's timezone.
final FutureProvider<SmsSendingSettings> smsSendingSettingsProvider =
    FutureProvider.autoDispose<SmsSendingSettings>((Ref ref) async {
      final String? orgId = ref.watch(claimsProvider)?.orgId;
      if (orgId == null) return const SmsSendingSettings();
      return ref.watch(smsModemRepositoryProvider).sendingSettings(orgId);
    });

class SmsSettingsPanel extends StatefulWidget {
  const SmsSettingsPanel({
    required this.devices,
    required this.settings,
    super.key,
  });

  final List<SmsModemDevice> devices;
  final AsyncValue<SmsSendingSettings> settings;

  @override
  State<SmsSettingsPanel> createState() => _SmsSettingsPanelState();
}

class _SmsSettingsPanelState extends State<SmsSettingsPanel> {
  bool _open = false;

  /// A refused value is never left out of sight.
  void _show() {
    if (!_open) setState(() => _open = true);
  }

  @override
  Widget build(BuildContext context) => SmsCollapsible(
    title: 'SIM settings',
    open: _open,
    onToggle: () => setState(() => _open = !_open),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final SmsModemDevice device in widget.devices) ...<Widget>[
          _ModemSettings(
            key: ValueKey<String>('sms-settings-${device.id}'),
            device: device,
            named: widget.devices.length > 1,
            onInvalid: _show,
          ),
          const Divider(height: Brand.spaceLg),
        ],
        _RetryPolicy(settings: widget.settings, onInvalid: _show),
      ],
    ),
  );
}

/// The four values of the form, as text.
class _Values {
  const _Values(this.limit, this.ussd, this.gap, this.pause);

  factory _Values.of(SmsModemStatus? modem) => _Values(
    '${modem?.dailyLimit ?? kSmsDailyLimitDefault}',
    modem?.balanceUssd ?? '',
    '${modem?.sendGapSec ?? kSmsSendGapDefault}',
    '${modem?.networkPauseMin ?? kSmsNetworkPauseDefault}',
  );

  final String limit;
  final String ussd;
  final String gap;
  final String pause;

  List<String> get all => <String>[limit, ussd, gap, pause];
}

class _ModemSettings extends ConsumerStatefulWidget {
  const _ModemSettings({
    required this.device,
    required this.named,
    required this.onInvalid,
    super.key,
  });

  final SmsModemDevice device;
  final bool named;
  final VoidCallback onInvalid;

  @override
  ConsumerState<_ModemSettings> createState() => _ModemSettingsState();
}

class _ModemSettingsState extends ConsumerState<_ModemSettings> {
  /// What the database last said, which edits are measured against.
  late List<String> _saved = _Values.of(widget.device.modem).all;
  late final List<TextEditingController> _fields = <TextEditingController>[
    for (final String value in _saved) TextEditingController(text: value),
  ];
  List<String?> _errors = List<String?>.filled(4, null);
  bool _saving = false;

  /// The switch's position while its write is in flight.
  bool? _switching;

  @override
  void didUpdateWidget(_ModemSettings oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The 15 s re-read moves only the fields nobody has touched.
    final List<String> next = _Values.of(widget.device.modem).all;
    for (int i = 0; i < next.length; i++) {
      if (_fields[i].text == _saved[i] && next[i] != _saved[i]) {
        _fields[i].text = next[i];
      }
    }
    _saved = next;
  }

  @override
  void dispose() {
    for (final TextEditingController field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  bool get _dirty =>
      <int>[0, 1, 2, 3].any((int i) => _fields[i].text.trim() != _saved[i]);

  /// Runs one write, says how it went and re-reads the modems.
  Future<bool> _write(Future<void> Function() write, String success) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String name = widget.device.name;
    bool ok = true;
    String message = '$name: $success';
    try {
      await write();
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      ok = false;
      message = smsWriteMayHaveRun(failure)
          ? '$name: $_maybeSaved'
          : '$name: ${failure.message}';
    }
    if (mounted) {
      ref.invalidate(smsModemDevicesProvider);
      try {
        await ref.read(smsModemDevicesProvider.future);
      } catch (_) {
        // The section says it could not refresh.
      }
    }
    smsToast(messenger, message);
    return ok;
  }

  Future<void> _setEnabled(bool enabled) async {
    if (_switching != null) return;
    if (!enabled) {
      final bool confirmed = await smsConfirm(
        context,
        title: 'Turn off the SIM on ${widget.device.name}?',
        body: 'On the SIM route, SMS then wait until it is back on.',
        action: 'Turn off',
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _switching = enabled);
    await _write(
      () => ref
          .read(smsModemRepositoryProvider)
          .updateSmsModemSettings(widget.device.id, enabled: enabled),
      enabled
          ? 'SIM on.'
          : 'SIM off. On the SIM route, SMS now wait until it is back on.',
    );
    if (mounted) setState(() => _switching = null);
  }

  Future<void> _save() async {
    if (_saving) return;
    final List<String> text = <String>[
      for (final TextEditingController field in _fields) field.text.trim(),
    ];
    final ({int? value, String? error}) limit = validateDailyLimit(text[0]);
    final String? ussdError = validateBalanceUssd(text[1]);
    final ({int? value, String? error}) gap = validateSendGap(text[2]);
    final ({int? value, String? error}) pause = validateNetworkPause(text[3]);
    final List<String?> errors = <String?>[
      limit.error,
      ussdError,
      gap.error,
      pause.error,
    ];
    setState(() => _errors = errors);
    if (errors.any((String? error) => error != null)) {
      widget.onInvalid();
      return;
    }
    final List<String> saved = _saved;
    setState(() => _saving = true);
    final bool ok = await _write(
      () => ref
          .read(smsModemRepositoryProvider)
          .updateSmsModemSettings(
            widget.device.id,
            dailyLimit: text[0] == saved[0] ? null : limit.value,
            balanceUssd: text[1] == saved[1] ? null : text[1],
            sendGapSec: text[2] == saved[2] ? null : gap.value,
            networkPauseMin: text[3] == saved[3] ? null : pause.value,
          ),
      'SIM settings saved.',
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (!ok) return;
      // Show what the database kept ("030" is 30), whether or not the
      // re-read got through.
      _saved = <String>[
        '${limit.value}',
        text[1],
        '${gap.value}',
        '${pause.value}',
      ];
      for (int i = 0; i < _fields.length; i++) {
        _fields[i].text = _saved[i];
      }
    });
  }

  Widget _field(
    int index,
    String name,
    String label, {
    String? hint,
    String? helper,
    TextInputType keyboard = TextInputType.number,
  }) => Padding(
    padding: const EdgeInsets.only(top: Brand.spaceMd),
    child: TextField(
      key: ValueKey<String>('sms-$name-${widget.device.id}'),
      controller: _fields[index],
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        errorText: _errors[index],
        isDense: true,
      ),
      onChanged: (_) => setState(() => _errors[index] = null),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      SwitchListTile(
        key: ValueKey<String>('sms-enabled-${widget.device.id}'),
        contentPadding: EdgeInsets.zero,
        title: Text(
          widget.named ? 'SIM enabled · ${widget.device.name}' : 'SIM enabled',
        ),
        value: _switching ?? widget.device.modem?.enabled ?? true,
        onChanged: _switching != null
            ? null
            : (bool next) => unawaited(_setEnabled(next)),
      ),
      _field(0, 'limit', 'Daily limit (SMS parts)'),
      _field(
        1,
        'ussd',
        'Balance code (USSD)',
        hint: '*400#',
        keyboard: TextInputType.phone,
      ),
      _field(
        2,
        'gap',
        'Gap between SMS (seconds)',
        helper: 'Sending pace: ${smsPaceHint(_fields[2].text)}',
      ),
      _field(3, 'pause', 'Pause after network refusal (min)'),
      const SizedBox(height: Brand.spaceSm),
      Row(
        children: <Widget>[
          const SmsInfoButton(title: 'Sending pace', body: kSmsPacingHelp),
          const Spacer(),
          FilledButton.tonal(
            key: ValueKey<String>('sms-save-${widget.device.id}'),
            onPressed: _saving || !_dirty ? null : () => unawaited(_save()),
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
    ],
  );
}

class _RetryPolicy extends ConsumerWidget {
  const _RetryPolicy({required this.settings, required this.onInvalid});

  final AsyncValue<SmsSendingSettings> settings;
  final VoidCallback onInvalid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SmsSendingSettings? value = settings.value;
    if (value == null) {
      return settings.hasError
          ? Row(
              children: <Widget>[
                Expanded(child: Text(mapError(settings.error!).message)),
                TextButton(
                  onPressed: () => ref.invalidate(smsSendingSettingsProvider),
                  child: const Text('Try again'),
                ),
              ],
            )
          : const SkeletonRows(count: 1, horizontalPadding: 0);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: _PolicyField(
            name: 'sms-retry-max',
            label: 'Retries',
            unit: 'tries',
            saved: value.retryMax,
            validate: validateRetryMax,
            write: (SmsModemRepository repository, int next) =>
                repository.setSmsRetryMax(next),
            onInvalid: onInvalid,
          ),
        ),
        const SizedBox(width: Brand.spaceSm),
        Expanded(
          child: _PolicyField(
            name: 'sms-give-up-hours',
            label: 'Give up after',
            unit: 'hours',
            saved: value.giveUpHours,
            validate: validateGiveUpHours,
            write: (SmsModemRepository repository, int next) =>
                repository.setSmsGiveUpHours(next),
            onInvalid: onInvalid,
          ),
        ),
        const SmsInfoButton(
          title: 'Retries',
          body:
              'A message that fails this many times, or is still waiting after '
              'this long, is marked failed. It never moves to the other route.',
        ),
      ],
    );
  }
}

/// A number box that saves when it is left, and only when the value changed.
class _PolicyField extends ConsumerStatefulWidget {
  const _PolicyField({
    required this.name,
    required this.label,
    required this.unit,
    required this.saved,
    required this.validate,
    required this.write,
    required this.onInvalid,
  });

  final String name;
  final String label;
  final String unit;
  final int saved;
  final ({int? value, String? error}) Function(String) validate;
  final Future<void> Function(SmsModemRepository, int) write;
  final VoidCallback onInvalid;

  @override
  ConsumerState<_PolicyField> createState() => _PolicyFieldState();
}

class _PolicyFieldState extends ConsumerState<_PolicyField> {
  late final TextEditingController _text = TextEditingController(
    text: '${widget.saved}',
  );
  final FocusNode _focus = FocusNode();
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) unawaited(_commit());
    });
  }

  @override
  void didUpdateWidget(_PolicyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.saved != widget.saved) _text.text = '${widget.saved}';
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _commit() async {
    if (_saving || !mounted) return;
    final String typed = _text.text.trim();
    if (typed.isEmpty || typed == '${widget.saved}') {
      _text.text = '${widget.saved}';
      setState(() => _error = null);
      return;
    }
    final ({int? value, String? error}) checked = widget.validate(typed);
    setState(() => _error = checked.error);
    if (checked.error != null) {
      widget.onInvalid();
      return;
    }
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    String message = 'Retry settings saved.';
    try {
      await widget.write(ref.read(smsModemRepositoryProvider), checked.value!);
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      message = smsWriteMayHaveRun(failure)
          ? 'SMS retries: $_maybeSaved'
          : 'SMS retries: ${failure.message}';
    }
    if (mounted) {
      ref.invalidate(smsSendingSettingsProvider);
      try {
        await ref.read(smsSendingSettingsProvider.future);
      } catch (_) {
        // The panel shows the read's own error.
      }
      if (mounted) {
        // The database's value: the new one, or the old one after a refusal.
        _text.text = '${widget.saved}';
        setState(() => _saving = false);
      }
    }
    smsToast(messenger, message);
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: ValueKey<String>(widget.name),
    controller: _text,
    focusNode: _focus,
    enabled: !_saving,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.done,
    onTapOutside: (_) => _focus.unfocus(),
    decoration: InputDecoration(
      labelText: widget.label,
      suffixText: widget.unit,
      errorText: _error,
      errorMaxLines: 2,
      isDense: true,
    ),
  );
}
