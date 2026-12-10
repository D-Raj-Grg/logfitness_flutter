// Settings → Notifications. Owner only.
//
// Port of `logfitness_saas/app/(app)/settings/notifications/page.tsx`, in the
// same three parts: "Sending" (the SMS route, then one collapsible gateway per
// channel), "Automatic messages" (which rules are on, and when) and "Wording".
//
// Where the phone differs from the console is layout: everything is collapsed
// until asked for, and the longer explanations sit behind info buttons.
//
// **Each gateway row carries that channel's state**, so a gym with SMS working
// and email half-configured does not have to open anything to see it.
//
// Owner-only twice over. `StaffCapability.configureNotifications` decides
// whether the row in Settings is offered and whether this screen renders; RLS
// decides whether anything can actually be read or written, and the two are
// deliberately independent (see `staff_capabilities.dart`). The RLS half has a
// sharp edge worth naming: `notification_providers` has an owner-only SELECT
// policy, so a manager reaching this screen would get an **empty list rather
// than a refusal** and be told a gym with three gateways has none. That is why
// the capability gate is here and not only on the Settings row.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/settings/notifications/disclosure.dart';
import 'package:logfitness_flutter/features/settings/notifications/gateway_form.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_controllers.dart';
import 'package:logfitness_flutter/features/settings/notifications/rules_form.dart';
import 'package:logfitness_flutter/features/settings/notifications/sms/sms_sending_section.dart';
import 'package:logfitness_flutter/features/settings/notifications/template_editor.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// The three channels, in the console's order.
const List<NotificationChannel> kNotificationChannels = <NotificationChannel>[
  NotificationChannel.sms,
  NotificationChannel.viber,
  NotificationChannel.email,
];

/// What one channel's row says about itself.
enum ChannelReadiness {
  /// An active gateway with a token stored.
  connected,

  /// A gateway exists but `is_active` is false. Nothing goes out, and nothing
  /// is lost -- the account details are still here.
  paused,

  /// An active gateway with no credential. Configured and mute: every send
  /// lands in the log as "Not sent". Not one of the console's three states --
  /// it carries this as a separate badge -- but calling it Connected would be
  /// a lie and calling it Not set up would throw the row away.
  noToken,

  /// Nothing has been set up on this channel.
  notSetUp,
}

String channelReadinessLabel(ChannelReadiness readiness) => switch (readiness) {
  ChannelReadiness.connected => 'Connected',
  ChannelReadiness.paused => 'Paused',
  ChannelReadiness.noToken => 'No token',
  ChannelReadiness.notSetUp => 'Not set up',
};

ChannelReadiness channelReadiness(
  NotificationProvider? gateway,
  bool hasToken,
) {
  if (gateway == null) return ChannelReadiness.notSetUp;
  if (!gateway.isActive) return ChannelReadiness.paused;
  return hasToken ? ChannelReadiness.connected : ChannelReadiness.noToken;
}

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool allowed = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.configureNotifications);

    if (!allowed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: const FailureView(
          failure: AppFailure(
            FailureKind.refused,
            'Only an owner can change how this gym sends messages.',
          ),
        ),
      );
    }

    // Nothing above the tabs waits on a read: a save invalidates the reads, and
    // a spinner in place of the tabs would throw the owner back to the first.
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: <Widget>[
                Tab(
                  key: ValueKey<String>('notifications-tab-sending'),
                  text: 'Sending',
                ),
                Tab(
                  key: ValueKey<String>('notifications-tab-messages'),
                  text: 'Automatic messages',
                ),
                Tab(
                  key: ValueKey<String>('notifications-tab-wording'),
                  text: 'Wording',
                ),
              ],
            ),
            const Expanded(
              child: TabBarView(
                children: <Widget>[
                  _TabPage(
                    children: <Widget>[
                      SmsSendingSection(),
                      SizedBox(height: Brand.spaceMd),
                      _Gateways(),
                    ],
                  ),
                  _TabPage(children: <Widget>[RulesForm()]),
                  _TabPage(children: <Widget>[TemplateEditor()]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One tab's scroll view, kept alive once visited so that half-typed text
/// survives a look at another tab.
class _TabPage extends StatefulWidget {
  const _TabPage({required this.children});

  final List<Widget> children;

  @override
  State<_TabPage> createState() => _TabPageState();
}

class _TabPageState extends State<_TabPage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceMd,
        Brand.spaceMd,
        Brand.spaceXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: widget.children,
      ),
    );
  }
}

const String _kGatewaysAbout =
    'Your own accounts, so the credits and sender IDs are yours. Tokens are '
    'stored encrypted and cannot be read back, only replaced or cleared.';

/// The three channels' own gateway accounts, one collapsed row each. On the SIM
/// route the lot sits behind a single row.
class _Gateways extends ConsumerWidget {
  const _Gateways();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<GatewaySettings> gateways = ref.watch(
      notificationGatewaysProvider,
    );
    final AsyncValue<SmsSendingStatus?> sending = ref.watch(
      smsSendingStatusProvider,
    );

    if (gateways.hasError) {
      return AsyncValueView<GatewaySettings>(
        skeleton: const SkeletonRows(count: 3),
        value: gateways,
        onRetry: () => ref.invalidate(notificationGatewaysProvider),
        data: (GatewaySettings _) => const SizedBox.shrink(),
      );
    }
    // The rows decide whether SMS starts open once, when first built, so the
    // route has to be known (or have failed) by then.
    if (!gateways.hasValue || !(sending.hasValue || sending.hasError)) {
      return const SkeletonRows(count: 3);
    }

    final GatewaySettings settings = gateways.requireValue;
    final SmsRoute? route = (sending.value?.routeGuessed ?? true)
        ? null
        : sending.value!.route;
    final Widget rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final NotificationChannel channel in kNotificationChannels)
          _GatewayRow(
            key: ValueKey<String>('gateway-row-${channel.wire}'),
            channel: channel,
            settings: settings,
            initiallyExpanded:
                channel == NotificationChannel.sms && route == SmsRoute.gateway,
          ),
      ],
    );
    const Widget about = InfoButton(
      title: 'Gateways',
      message: _kGatewaysAbout,
    );

    if (route == SmsRoute.sim) {
      return Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: const ValueKey<String>('paid-gateways'),
          expansionAnimationStyle: disclosureAnimation(context),
          maintainState: true,
          shape: const Border(),
          collapsedShape: const Border(),
          title: const Row(
            children: <Widget>[
              Flexible(child: Text('Paid gateways')),
              about,
            ],
          ),
          // Viber and email still go out through theirs.
          subtitle: const Text('SMS: not used while SMS go through the SIM'),
          children: <Widget>[rows],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Flexible(
              child: Text('Gateways', style: theme.textTheme.titleSmall),
            ),
            about,
          ],
        ),
        Card(clipBehavior: Clip.antiAlias, child: rows),
      ],
    );
  }
}

class _GatewayRow extends StatelessWidget {
  const _GatewayRow({
    required this.channel,
    required this.settings,
    required this.initiallyExpanded,
    super.key,
  });

  final NotificationChannel channel;
  final GatewaySettings settings;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final NotificationProvider? gateway = settings.forChannel(channel);
    final bool hasToken = settings.tokenFor(gateway);
    final ChannelReadiness readiness = channelReadiness(gateway, hasToken);

    return ExpansionTile(
      key: ValueKey<String>('channel-tab-${channel.wire}'),
      initiallyExpanded: initiallyExpanded,
      expansionAnimationStyle: disclosureAnimation(context),
      // Closing a row must not throw away what was typed into it.
      maintainState: true,
      shape: const Border(),
      collapsedShape: const Border(),
      leading: Icon(switch (channel) {
        NotificationChannel.sms => Icons.sms_outlined,
        NotificationChannel.email => Icons.mail_outline,
        _ => Icons.chat_bubble_outline,
      }),
      title: Text(notificationChannelLabel(channel)),
      subtitle: Text(
        channelReadinessLabel(readiness),
        style: theme.textTheme.bodySmall?.copyWith(
          color: switch (readiness) {
            ChannelReadiness.noToken => theme.colorScheme.error,
            ChannelReadiness.connected => theme.colorScheme.primary,
            _ => theme.colorScheme.onSurfaceVariant,
          },
        ),
      ),
      children: <Widget>[
        GatewayForm(
          // Keyed on the row itself, so a save rebuilds the form from what the
          // database ended up with rather than from whatever was typed into it.
          key: ValueKey<String>(
            'gateway-${channel.wire}-${gateway?.id}-${gateway?.updatedAt}',
          ),
          channel: channel,
          gateway: gateway,
          hasToken: hasToken,
        ),
      ],
    );
  }
}
