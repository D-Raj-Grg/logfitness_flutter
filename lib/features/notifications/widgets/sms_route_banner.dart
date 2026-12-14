// Says, above a list of messages, why SMS cannot go out right now on the route
// the owner picked.
//
// Dart twin of `components/notifications/sms-route-banner.tsx`, with the same
// sentences. Renders nothing when SMS can send -- a banner that is always there
// is one nobody reads -- and, on the SIM route, only a quiet line when the SIM
// is away, because messages wait for it and go out when it is back; that is
// worth knowing, not worth alarming over.
//
// OWNER-ONLY, like the console's. The answer is partly derived from
// `notification_providers`, which RLS empties for a manager rather than
// refusing, so showing it to anyone else would tell a manager that a gym with
// three gateways has none. The gate is here, on `configureNotifications`, and
// not left to the host screen, so placing this widget somewhere new cannot
// reopen that.
//
// NO LINKS, unlike the console's, which links to its "Set one up" / "Connect
// one" / "Check the SIM" settings. Here those are under Settings >
// Notifications, and the sentences stop where the links began.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

class SmsRouteBanner extends ConsumerWidget {
  const SmsRouteBanner({required this.idle, super.key});

  /// What the screen does with no way to send, e.g. "Reminders are worked out
  /// but wait." Said under the headline when SMS cannot go out at all.
  final String idle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool owner = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.configureNotifications);
    if (!owner) return const SizedBox.shrink();

    // Loading and failed both draw nothing: the banner is a hint, and it must
    // never take the page down (the console's own words).
    final SmsSendingStatus? status = ref.watch(smsSendingStatusProvider).value;
    // A guessed route would be worded here as the owner's choice.
    if (status == null || status.routeGuessed) return const SizedBox.shrink();

    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    if (status.route == SmsRoute.sim && status.canSend) {
      if (!status.simOffline) return const SizedBox.shrink();
      final DateTime? since = status.simOfflineSince;
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          Brand.spaceMd,
          Brand.spaceSm,
          Brand.spaceMd,
          0,
        ),
        child: Text(
          key: const ValueKey<String>('sms-route-sim-offline'),
          '${since == null ? 'The SIM has not come online yet.' : 'SIM offline since ${formatTime(since)}.'} '
          'Messages wait and send when it is back.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      );
    }

    if (status.canSend) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        0,
      ),
      child: Container(
        key: const ValueKey<String>('sms-route-cannot-send'),
        width: double.infinity,
        padding: const EdgeInsets.all(Brand.spaceMd),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Brand.radiusMedium),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              status.route == SmsRoute.sim
                  ? 'SMS goes through the SIM, but no SIM modem is set up'
                  : 'SMS goes through a gateway, but none is connected',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: Brand.spaceXs),
            Text(
              idle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
