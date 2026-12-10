// SMS sending, at the top of Settings > Notifications: the web's Sending tab
// above the gateways (`sms-route-control.tsx`, `sms-routing-card.tsx`), laid
// out summary-first for a phone. The route and each SIM's state are on screen;
// everything that is only read or changed now and then is behind "Details",
// "SIM settings" or an info button.
//
// Owner only: every write here is refused to anyone else.
//
// A column that never scrolls: the host list does. It keeps itself alive in
// that list so scrolling away does not drop a half-typed value or the progress
// of a command.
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
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_modem_card.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_settings_panel.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// The modem reports every 60 s; 15 s shows a change within one beat.
const Duration kSmsRefreshInterval = Duration(seconds: 15);

class SmsSendingSection extends ConsumerWidget {
  const SmsSendingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool allowed = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.configureNotifications);
    return allowed ? const _Sending() : const SizedBox.shrink();
  }
}

class _Sending extends ConsumerStatefulWidget {
  const _Sending();

  @override
  ConsumerState<_Sending> createState() => _SendingState();
}

class _SendingState extends ConsumerState<_Sending>
    with AutomaticKeepAliveClientMixin {
  late final AppLifecycleListener _lifecycle;
  late final Timer _timer;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(kSmsRefreshInterval, (_) => _refresh());
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void dispose() {
    _timer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted || !smsOnScreen(context)) return;
    ref.invalidate(smsModemDevicesProvider);
    // Also on its own: with no SIM, a gateway connected below changes it.
    ref.invalidate(smsSendingStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final AsyncValue<SmsSendingStatus?> status = ref.watch(
      smsSendingStatusProvider,
    );
    final AsyncValue<List<SmsModemDevice>> modems = ref.watch(
      smsModemDevicesProvider,
    );
    final AsyncValue<SmsSendingSettings> settings = ref.watch(
      smsSendingSettingsProvider,
    );
    final DateTime now = ref.watch(smsRouteClockProvider)();
    final List<SmsModemDevice>? devices = modems.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _RouteControl(status: status),
        const SizedBox(height: Brand.spaceMd),
        if (devices == null)
          modems.hasError
              ? _LoadFailed(
                  message: mapError(modems.error!).message,
                  onRetry: () => ref.invalidate(smsModemDevicesProvider),
                )
              : const SkeletonRows(count: 1, horizontalPadding: 0)
        else if (devices.isEmpty)
          Text(
            'No device carries a SIM yet. Fit a SIM800L module to a door '
            'board, then turn on SIM modem for that device under Settings → '
            'Devices.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else ...<Widget>[
          if (modems.hasError)
            Text(
              'Could not refresh. Showing the last reading.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: smsWarningColor(context)),
            ),
          for (final SmsModemDevice device in devices)
            SmsModemCard(
              key: ValueKey<String>('sms-modem-${device.id}'),
              device: device,
              route: (status.value?.routeGuessed ?? true)
                  ? null
                  : status.value!.route,
              now: now,
              timezone: (settings.value ?? const SmsSendingSettings()).timezone,
            ),
          if (devices.length > 1)
            Text(
              'More than one device has SIM modem on. One online SIM sends at '
              'a time.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
        SmsSettingsPanel(
          devices: devices ?? const <SmsModemDevice>[],
          settings: settings,
        ),
      ],
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
      TextButton(onPressed: onRetry, child: const Text('Try again')),
    ],
  );
}

const Map<SmsRoute, String> _routeShort = <SmsRoute, String>{
  SmsRoute.sim: 'No fallback: messages wait for the SIM.',
  SmsRoute.gateway: 'Every SMS goes through the paid gateway.',
};

const Map<SmsRoute, String> _routeLine = <SmsRoute, String>{
  SmsRoute.sim:
      'No fallback: if the SIM is offline, messages wait and send when it is '
      'back.',
  SmsRoute.gateway:
      'Every SMS goes through the paid gateway. The SIM still handles calls '
      'and replies.',
};

class _RouteControl extends ConsumerStatefulWidget {
  const _RouteControl({required this.status});

  final AsyncValue<SmsSendingStatus?> status;

  @override
  ConsumerState<_RouteControl> createState() => _RouteControlState();
}

class _RouteControlState extends ConsumerState<_RouteControl> {
  bool _saving = false;

  Future<void> _switchTo(SmsRoute route) async {
    final bool confirmed = await smsConfirm(
      context,
      title: route == SmsRoute.sim
          ? 'Send SMS through the SIM?'
          : 'Send SMS through the gateway?',
      body: 'This changes how every SMS goes out. ${_routeLine[route]}',
      action: 'Switch',
    );
    if (!confirmed || !mounted || _saving) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    String message = route == SmsRoute.sim
        ? 'SMS now go through the SIM.'
        : 'SMS now go through the gateway.';
    try {
      await ref.read(smsModemRepositoryProvider).setSmsRoute(route);
    } catch (error, stackTrace) {
      final AppFailure failure = mapError(error, stackTrace);
      message = smsWriteMayHaveRun(failure)
          ? 'SMS route: no reply from the server, so it may have changed. '
                'Check before trying again.'
          : 'SMS route: ${failure.message}';
    }
    if (mounted) {
      // Re-read whatever happened, so the control shows the database's answer.
      ref.invalidate(smsSendingStatusProvider);
      try {
        await ref.read(smsSendingStatusProvider.future);
      } catch (_) {
        // The provider carries the error; the control shows it.
      }
      if (mounted) setState(() => _saving = false);
    }
    smsToast(messenger, message);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SmsSendingStatus? status = widget.status.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Send SMS through',
                style: theme.textTheme.titleSmall,
              ),
            ),
            SmsInfoButton(
              title: 'Send SMS through',
              body:
                  'SIM: ${_routeLine[SmsRoute.sim]}\n\n'
                  'Gateway: ${_routeLine[SmsRoute.gateway]}',
            ),
          ],
        ),
        if (status == null && widget.status.hasError)
          _LoadFailed(
            message: mapError(widget.status.error!).message,
            onRetry: () => ref.invalidate(smsSendingStatusProvider),
          )
        else if (status == null)
          const SkeletonRows(count: 1, horizontalPadding: 0)
        else if (status.routeGuessed)
          _LoadFailed(
            message: 'Could not read how SMS is sent.',
            onRetry: () => ref.invalidate(smsSendingStatusProvider),
          )
        else ...<Widget>[
          SegmentedButton<SmsRoute>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<SmsRoute>>[
              ButtonSegment<SmsRoute>(value: SmsRoute.sim, label: Text('SIM')),
              ButtonSegment<SmsRoute>(
                value: SmsRoute.gateway,
                label: Text('Gateway'),
              ),
            ],
            selected: <SmsRoute>{status.route},
            onSelectionChanged: _saving
                ? null
                : (Set<SmsRoute> next) => unawaited(_switchTo(next.first)),
          ),
          const SizedBox(height: Brand.spaceXs),
          Text(
            _routeShort[status.route]!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (!status.canSend) ...<Widget>[
            const SizedBox(height: Brand.spaceXs),
            Text(
              status.route == SmsRoute.sim
                  ? 'No SIM is enabled, so no SMS goes out. Turn a SIM on '
                        'below, or switch to Gateway.'
                  : 'No SMS gateway is connected with a token, so no SMS goes '
                        'out. Connect one below.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: smsWarningColor(context),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
