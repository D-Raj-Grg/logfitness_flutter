// One SIM at a glance: name, online, signal, today's count and whatever is
// wrong. Its commands are in the overflow menu, with their progress below.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/notifications/sms_modem_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/request_labels.dart';
import 'package:logfitness_flutter/features/common/motion.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_common.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_test_dialog.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_validation.dart';

/// Every 3 s for two minutes, which is two heartbeats, then slower until the
/// command is final: the server holds it for ten, and it can still run.
const Duration kSmsCommandPollInterval = Duration(seconds: 3);
const int kSmsCommandPollMax = 40;
const Duration kSmsCommandSlowPollInterval = Duration(seconds: 15);

class SmsModemCard extends ConsumerStatefulWidget {
  const SmsModemCard({
    required this.device,
    required this.route,
    required this.now,
    required this.timezone,
    super.key,
  });

  final SmsModemDevice device;

  /// Null while unknown, to word an offline SIM.
  final SmsRoute? route;
  final DateTime now;
  final String timezone;

  @override
  ConsumerState<SmsModemCard> createState() => _SmsModemCardState();
}

class _SmsModemCardState extends ConsumerState<SmsModemCard> {
  DeviceCommand? _command;

  /// Every action off: one is being queued, or one other than a test SMS runs.
  bool _busy = false;

  /// The test SMS still pending, which keeps only "Send test SMS" off.
  DeviceCommand? _test;
  late DateTime _testQueuedAt;
  Timer? _poll;
  bool _polling = false;
  int _attempts = 0;
  late DateTime _queuedAt;
  bool _detailsOpen = false;
  bool _errorOpen = false;

  @override
  void initState() {
    super.initState();
    // A test SMS queued before this screen was left can still go out.
    _busy = true;
    unawaited(_resume());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _choose(DeviceCommandKind kind) async {
    if (_busy || (kind == DeviceCommandKind.testSms && _test != null)) return;
    String? to;
    String? body;
    if (kind == DeviceCommandKind.testSms) {
      final SmsTest? test = await showSmsTestDialog(context);
      if (test == null) return;
      to = test.to;
      body = test.body;
    } else if (kind == DeviceCommandKind.restartDevice) {
      final bool confirmed = await smsConfirm(
        context,
        title: 'Restart ${widget.device.name}?',
        body:
            'The whole board reboots, door reader included. The door does not '
            'answer taps for about half a minute while it comes back.',
        action: 'Restart device',
      );
      if (!confirmed) return;
    }
    if (mounted) await _run(kind, to: to, body: body);
  }

  Future<void> _run(DeviceCommandKind kind, {String? to, String? body}) async {
    if (_busy) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    _poll?.cancel();
    setState(() {
      _busy = true;
      _command = null;
    });
    if (kind == DeviceCommandKind.testSms) {
      // One may be waiting that this screen does not know of: a lost reply, or
      // a failed read on open. Not knowing, nothing is sent.
      DeviceCommand? waiting;
      try {
        waiting = await ref
            .read(smsModemRepositoryProvider)
            .readPendingTestSms(widget.device.id);
      } catch (_) {
        smsToast(
          messenger,
          'Could not check for a waiting test SMS, so nothing was sent.',
        );
        if (mounted) setState(() => _busy = false);
        return;
      }
      if (waiting != null) {
        smsToast(
          messenger,
          'A test SMS is still waiting, so another was not sent.',
        );
        if (mounted) _follow(waiting);
        return;
      }
      if (!mounted) return;
    }
    final DeviceCommand queued;
    try {
      queued = await ref
          .read(smsModemRepositoryProvider)
          .queueDeviceCommand(widget.device.id, kind, to: to, body: body);
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      final bool mayHaveRun = smsWriteMayHaveRun(failure);
      smsToast(
        messenger,
        mayHaveRun
            ? '${kind.label}: no reply from the server, so it may have been '
                  'queued. Wait a minute before trying again.'
            : '${kind.label}: ${failure.message}',
      );
      if (!mounted) return;
      if (_test != null) {
        _follow(_test!, since: _testQueuedAt);
      } else if (mayHaveRun && kind == DeviceCommandKind.testSms) {
        await _resume();
      } else {
        setState(() => _busy = false);
      }
      return;
    }
    smsToast(
      messenger,
      '${kind.label} queued. The device picks it up within a minute.',
    );
    if (mounted) _follow(queued);
  }

  /// Follows the test SMS still pending on the server, else frees the actions.
  Future<void> _resume() async {
    DeviceCommand? pending;
    try {
      pending = await ref
          .read(smsModemRepositoryProvider)
          .readPendingTestSms(widget.device.id);
    } catch (_) {
      // Not knowing must not lock the SIM's actions for good.
    }
    if (!mounted) return;
    if (pending == null) {
      setState(() => _busy = false);
    } else {
      _follow(pending);
    }
  }

  /// Polls [command] until it is final.
  void _follow(DeviceCommand command, {DateTime? since}) {
    final bool test = command.kind == DeviceCommandKind.testSms;
    _queuedAt = since ?? ref.read(smsRouteClockProvider)();
    if (test) {
      _test = command;
      _testQueuedAt = _queuedAt;
    }
    setState(() {
      _busy = !test;
      _command = command;
    });
    _attempts = 0;
    _poll?.cancel();
    _poll = Timer.periodic(kSmsCommandPollInterval, (_) => _tick());
  }

  Future<void> _tick() async {
    if (!mounted || _polling || !smsOnScreen(context)) return;
    final DeviceCommand current = _command!;
    _polling = true;
    _attempts++;
    DeviceCommand latest = current;
    try {
      final DeviceCommand read =
          await ref
              .read(smsModemRepositoryProvider)
              .readDeviceCommand(current.id, current.kind) ??
          current;
      // Only on an answer: a missed poll says nothing about the command.
      if (!mounted) return;
      latest = read.aged(
        ref.read(smsRouteClockProvider)().difference(_queuedAt),
      );
    } catch (_) {
      // A missed poll is not the command failing; the next tick asks again.
    }
    _polling = false;
    // Another action may have been chosen while this one was being read.
    if (!mounted || _command?.id != current.id) return;
    setState(() => _command = latest);
    final String label = latest.kind.label;
    if (!latest.status.finished) {
      if (_attempts != kSmsCommandPollMax) return;
      _poll?.cancel();
      _poll = Timer.periodic(kSmsCommandSlowPollInterval, (_) => _tick());
      smsToast(
        ScaffoldMessenger.of(context),
        '$label: no result after two minutes. It may still '
        '${latest.kind == DeviceCommandKind.testSms ? 'send, so do not send another' : 'run'}. '
        'The result will show here.',
      );
      return;
    }

    _poll?.cancel();
    if (latest.kind == DeviceCommandKind.testSms) _test = null;
    setState(() => _busy = false);
    final String result = latest.result == null ? '' : ' ${latest.result}';
    smsToast(ScaffoldMessenger.of(context), switch (latest.status) {
      DeviceCommandStatus.done => '$label: done.$result',
      DeviceCommandStatus.failed => '$label: failed.$result',
      DeviceCommandStatus.expired => '$label: expired.$result',
      // Not final, so returned above.
      DeviceCommandStatus.picked || DeviceCommandStatus.queued => label,
    });
    ref.invalidate(smsModemDevicesProvider);
    // Back to the test SMS that this one was chosen over.
    if (_test != null) _follow(_test!, since: _testQueuedAt);
  }

  String _seen(DateTime? value) {
    if (value == null) return 'Never';
    return relativeTimeLabel(value, now: widget.now) ??
        formatDateTime(value, timeZone: widget.timezone);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final SmsModemDevice device = widget.device;
    final SmsModemStatus? modem = device.modem;
    final bool online = smsDeviceOnline(device, widget.now);
    final bool reported = modem?.lastSeenAt != null;
    final String? reason = online
        ? null
        : smsDeviceOfflineReason(device, widget.now);
    final TextStyle? muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: Brand.spaceSm),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Brand.spaceMd,
          Brand.spaceXs,
          Brand.spaceXs,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Wrap(
                    spacing: Brand.spaceSm,
                    runSpacing: Brand.spaceXs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(device.name, style: theme.textTheme.titleSmall),
                      _Badge(
                        label: online ? 'Online' : 'Offline',
                        color: online ? scheme.primary : scheme.outline,
                      ),
                      if (modem?.paused ?? false)
                        _Badge(
                          label: 'Paused',
                          color: smsWarningColor(context),
                        ),
                    ],
                  ),
                ),
                if (reported && online) _SignalBars(csq: modem!.csq),
                _menu(modem),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: Brand.spaceMd - 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (reason != null)
                    Text(
                      widget.route == SmsRoute.sim
                          ? '$reason. SMS wait until it is back.'
                          : '$reason.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: smsWarningColor(context),
                      ),
                    ),
                  if (reported) ...<Widget>[
                    const SizedBox(height: Brand.spaceSm),
                    _DailyUsage(
                      sent: smsSentTodayFor(
                        modem!,
                        orgWallClock(
                          widget.now,
                          timeZone: widget.timezone,
                        ).toIso8601String().substring(0, 10),
                      ),
                      limit: modem.dailyLimit,
                    ),
                  ] else
                    Text(
                      'This device has not reported a SIM yet. Flash the SMS '
                      'firmware onto it and it shows up here within a minute '
                      'of booting.',
                      style: muted,
                    ),
                  if (reported && (modem!.lastError ?? '').isNotEmpty)
                    _lastError(modem),
                  Reveal(
                    child: _command == null
                        ? null
                        : _CommandProgress(command: _command!),
                  ),
                  SmsCollapsible(
                    title: 'Details',
                    open: _detailsOpen,
                    onToggle: () =>
                        setState(() => _detailsOpen = !_detailsOpen),
                    child: _details(modem),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menu(SmsModemStatus? modem) {
    final bool hasUssd = (modem?.balanceUssd ?? '').isNotEmpty;
    return PopupMenuButton<DeviceCommandKind>(
      key: ValueKey<String>('sms-actions-${widget.device.id}'),
      tooltip: 'SIM actions',
      enabled: !_busy,
      onSelected: (DeviceCommandKind kind) => unawaited(_choose(kind)),
      itemBuilder: (BuildContext context) =>
          <PopupMenuEntry<DeviceCommandKind>>[
            PopupMenuItem<DeviceCommandKind>(
              value: DeviceCommandKind.checkBalance,
              enabled: hasUssd,
              child: Text(
                hasUssd
                    ? 'Check balance'
                    : 'Check balance (set a balance code first)',
              ),
            ),
            PopupMenuItem<DeviceCommandKind>(
              value: DeviceCommandKind.testSms,
              enabled: _test == null,
              child: const Text('Send test SMS'),
            ),
            const PopupMenuItem<DeviceCommandKind>(
              value: DeviceCommandKind.restartSim,
              child: Text('Restart SIM'),
            ),
            const PopupMenuItem<DeviceCommandKind>(
              value: DeviceCommandKind.restartDevice,
              child: Text('Restart device'),
            ),
          ],
    );
  }

  /// One line, opening to the whole error and what to do about a refusal.
  Widget _lastError(SmsModemStatus modem) {
    final ThemeData theme = Theme.of(context);
    final String error = modem.lastError!;
    final bool advice = isSmsNetworkRefusal(error);
    return InkWell(
      onTap: () => setState(() => _errorOpen = !_errorOpen),
      child: Padding(
        padding: const EdgeInsets.only(top: Brand.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Last error: $error',
                    maxLines: _errorOpen ? null : 1,
                    overflow: _errorOpen ? null : TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
                if (advice)
                  Icon(
                    _errorOpen ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
              ],
            ),
            Reveal(
              child: _errorOpen && advice
                  ? Text(
                      smsNetworkRefusalHelp(modem.networkPauseMin),
                      style: theme.textTheme.bodySmall,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _details(SmsModemStatus? modem) {
    final int? dbm = smsSignalDbm(modem?.csq);
    final String network = modem?.regState ?? 'unknown';
    final DateTime? balanceAt = modem?.balanceAt;
    final List<(String, String)> facts = <(String, String)>[
      ('Last seen', _seen(modem?.lastSeenAt)),
      if (modem?.lastSeenAt != null) ...<(String, String)>[
        ('Signal', dbm == null ? 'Unknown' : '$dbm dBm'),
        ('Operator', modem!.operatorName ?? 'Unknown'),
        ('SIM', modem.simState ?? 'Unknown'),
        ('Network', '${network[0].toUpperCase()}${network.substring(1)}'),
        ('Balance', modem.balanceText ?? 'Not checked'),
        if (balanceAt != null) ('Balance checked', _seen(balanceAt)),
        if (modem.fw != null) ('Firmware', modem.fw!),
      ],
    ];
    final ThemeData theme = Theme.of(context);
    return Column(
      children: <Widget>[
        for (final (String label, String value) in facts)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 120,
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(child: Text(value, style: theme.textTheme.bodySmall)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Icon(Icons.circle, size: 8, color: color),
      const SizedBox(width: Brand.spaceXs),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );
}

class _SignalBars extends StatelessWidget {
  const _SignalBars({required this.csq});

  final int? csq;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int bars = smsSignalBars(csq);
    return Semantics(
      label: 'Signal $bars of 4 bars',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (int bar = 1; bar <= 4; bar++)
            Container(
              width: 4,
              height: 4.0 * bar,
              margin: const EdgeInsets.only(left: 2),
              color: bar > bars
                  ? scheme.outlineVariant
                  : bars <= 1
                  ? smsWarningColor(context)
                  : scheme.onSurface,
            ),
        ],
      ),
    );
  }
}

class _DailyUsage extends StatelessWidget {
  const _DailyUsage({required this.sent, required this.limit});

  final int sent;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double share = limit > 0 ? (sent / limit).clamp(0, 1) : 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text('Sent today', style: theme.textTheme.bodySmall),
            ),
            Text('$sent / $limit', style: theme.textTheme.labelMedium),
          ],
        ),
        const SizedBox(height: Brand.spaceXs),
        LinearProgressIndicator(
          value: share,
          semanticsLabel: 'SMS sent by the SIM today',
          color: share >= 1
              ? theme.colorScheme.error
              : share >= 0.8
              ? smsWarningColor(context)
              : theme.colorScheme.primary,
        ),
        if (share >= 1)
          Text(
            'Limit reached. The rest wait until tomorrow.',
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
  }
}

class _CommandProgress extends StatelessWidget {
  const _CommandProgress({required this.command});

  final DeviceCommand command;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool bad =
        command.status == DeviceCommandStatus.failed ||
        command.status == DeviceCommandStatus.expired;
    return Padding(
      padding: const EdgeInsets.only(top: Brand.spaceSm),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '${command.kind.label} · ${command.status.label}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: bad ? theme.colorScheme.error : null,
              ),
            ),
            if (command.result != null)
              Text(command.result!, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
