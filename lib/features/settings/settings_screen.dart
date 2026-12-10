// The signed-in person's own settings — plus, for an owner, the one piece of
// org configuration that lives in this app.
//
// This file used to say that notification gateways stay on the web console.
// **That stopped being true on 2026-09-12**, when the whole notification
// surface — gateway, reminder schedule and the gym's own wording, along with
// the delivery log and sending by hand — was scoped into this app. The desk
// standing in front of a member who owes money can now text them and can see
// whether last night's reminder went out, and the owner can set all of that up
// from the phone.
//
// What is still console-only is **branch and staff administration**: creating
// branches, inviting staff, setting roles and branch assignments. Everything
// else a gym runs on reached parity here (CLAUDE.md, "Scope discipline";
// `TASKS.md`, "Staff parity programme" and "Notifications parity").
//
// Everything else on this screen is what this person, on this phone, can change
// about their own use of the app.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/app/legal_links.dart';
import 'package:logfitness_flutter/app/theme_mode_controller.dart';
import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/app_update/app_version_tile.dart';
import 'package:logfitness_flutter/features/common/failure_snackbar.dart';
import 'package:logfitness_flutter/features/settings/catalogue/branches_screen.dart';
import 'package:logfitness_flutter/features/settings/catalogue/fees_screen.dart';
import 'package:logfitness_flutter/features/settings/catalogue/plans_screen.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/settings/devices/devices_screen.dart';
import 'package:logfitness_flutter/features/settings/letterhead/letterhead_screen.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_controllers.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_screen.dart';
import 'package:logfitness_flutter/features/settings/preferences/preferences_screen.dart';
import 'package:logfitness_flutter/features/settings/schedule/schedule_screen.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

/// What the Messaging row says is working, e.g. "SMS through the SIM · Email
/// connected". Null until both have been read.
///
/// SMS is asked of [sms], not of the gateway rows: a gym sending through its
/// own SIM has no paid gateway and is very much set up. Viber and email are
/// the gateway rows.
String? messagingStatusLine(GatewaySettings? settings, SmsSendingStatus? sms) {
  if (settings == null || sms == null || sms.routeGuessed) return null;

  var needsToken = false;
  final List<String> connected = <String>[];
  for (final NotificationChannel channel in kNotificationChannels) {
    final NotificationProvider? gateway = settings.forChannel(channel);
    final ChannelReadiness readiness = channelReadiness(
      gateway,
      settings.tokenFor(gateway),
    );
    if (channel == NotificationChannel.sms) {
      // A gateway's missing token only matters while SMS goes that way.
      if (sms.route == SmsRoute.gateway &&
          readiness == ChannelReadiness.noToken) {
        needsToken = true;
      }
    } else if (readiness == ChannelReadiness.connected) {
      connected.add(notificationChannelLabel(channel));
    } else if (readiness == ChannelReadiness.noToken) {
      needsToken = true;
    }
  }

  String? smsLine;
  if (sms.route == SmsRoute.sim) {
    smsLine = !sms.canSend || !sms.simConfigured
        ? 'No SIM enabled'
        : sms.simOffline
        ? 'SMS through the SIM, offline'
        : 'SMS through the SIM';
  } else if (sms.canSend) {
    smsLine = switch (activeSmsGateway(settings.rows)?.provider) {
      null ||
      NotificationProviderKind.customHttp ||
      NotificationProviderKind.unknown => 'SMS through a gateway',
      final NotificationProviderKind kind =>
        'SMS through ${notificationGatewayLabel(kind)}',
    };
  }

  if (connected.isEmpty) {
    return smsLine ?? (needsToken ? 'Needs an API token' : 'Not set up');
  }
  return '${smsLine ?? 'SMS not set up'} · ${connected.join(', ')} connected';
}

/// What each mode is called on screen. "System" rather than "Automatic",
/// because it follows the phone's setting and saying so is shorter than
/// explaining it.
String themeModeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'System',
  ThemeMode.light => 'Light',
  ThemeMode.dark => 'Dark',
};

IconData themeModeIcon(ThemeMode mode) => switch (mode) {
  ThemeMode.system => Icons.brightness_auto_outlined,
  ThemeMode.light => Icons.light_mode_outlined,
  ThemeMode.dark => Icons.dark_mode_outlined,
};

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);
    final Set<StaffCapability> caps = ref.watch(staffCapabilitiesProvider);
    // Owner only. RLS says the same thing without consulting this line, and
    // says it differently: `notification_providers` has an owner-only SELECT
    // policy, so a manager who reached that screen anyway would be shown an
    // empty list rather than a refusal. Hiding the row is the only place the
    // distinction can be made honestly.
    final bool canConfigureNotifications = caps.contains(
      StaffCapability.configureNotifications,
    );
    final bool canManageOrgProfile = caps.contains(
      StaffCapability.manageOrgProfile,
    );
    // Owner and manager: the read-only branch list. Same set as
    // `viewBranchReports` (manager and up); branches are edited on the console.
    final bool canViewCatalogue = caps.contains(StaffCapability.viewBranchList);
    final bool canManagePlans = caps.contains(StaffCapability.managePlans);
    // Owner only: pricing the gym. Every seller reads the catalogue to quote a
    // sale; only the owner writes it.
    final bool canManageFees = caps.contains(StaffCapability.manageFees);
    // Owner and manager: the closed days. A manager may set the one org
    // setting this needs (`weekly_off`), so the row is not owner-only.
    final bool canManageSchedule = caps.contains(
      StaffCapability.manageGymSchedule,
    );

    // Owner and manager: the door readers.
    final bool canManageDevices = caps.contains(StaffCapability.manageDevices);

    // Only read for an owner: the provider's rows are owner-only in RLS.
    final String? messagingStatus = canConfigureNotifications
        ? messagingStatusLine(
            ref.watch(notificationGatewaysProvider).value,
            ref.watch(smsSendingStatusProvider).value,
          )
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Brand.spaceMd,
        Brand.spaceSm,
        Brand.spaceMd,
        Brand.spaceMd,
      ),
      children: <Widget>[
        if (canManageOrgProfile ||
            canViewCatalogue ||
            canManageSchedule ||
            canManageDevices)
          _Section(
            title: 'Gym profile',
            children: <Widget>[
              if (canManageOrgProfile)
                _NavRow(
                  key: const ValueKey<String>('settings-letterhead'),
                  icon: Icons.badge_outlined,
                  title: 'Letterhead and invoices',
                  subtitle: 'Name, address, PAN/VAT and logo',
                  builder: (_) => const LetterheadScreen(),
                ),
              if (canViewCatalogue)
                _NavRow(
                  key: const ValueKey<String>('settings-branches'),
                  icon: Icons.store_outlined,
                  title: 'Branches',
                  subtitle: 'Addresses and status, view only',
                  builder: (_) => const BranchesScreen(),
                ),
              if (canManageSchedule)
                _NavRow(
                  key: const ValueKey<String>('settings-schedule'),
                  icon: Icons.event_busy_outlined,
                  title: 'Gym schedule',
                  subtitle: 'Weekly days off and holidays',
                  builder: (_) => const ScheduleScreen(),
                ),
              if (canManageDevices)
                _NavRow(
                  key: const ValueKey<String>('settings-devices'),
                  icon: Icons.contactless_outlined,
                  title: 'Devices',
                  subtitle: 'RFID door readers and the SIM modem',
                  builder: (_) => const DevicesScreen(),
                ),
            ],
          ),
        if (canManagePlans)
          _Section(
            title: 'Plans',
            children: <Widget>[
              _NavRow(
                key: const ValueKey<String>('settings-plans'),
                icon: Icons.card_membership_outlined,
                title: 'Membership plans',
                subtitle: 'Price, term and branches',
                builder: (_) => const PlansScreen(),
              ),
              if (canManageFees)
                _NavRow(
                  key: const ValueKey<String>('settings-fees'),
                  icon: Icons.receipt_long_outlined,
                  title: 'Fees',
                  subtitle: 'Registration, card and other charges',
                  builder: (_) => const FeesScreen(),
                ),
            ],
          ),
        if (canConfigureNotifications)
          _Section(
            title: 'Messaging',
            children: <Widget>[
              // `Navigator.push`, not a `GoRoute`. In-shell navigation in this
              // app is imperative; `go_router` owns the shell-level routes only.
              _NavRow(
                key: const ValueKey<String>('settings-notifications'),
                icon: Icons.sms_outlined,
                title: 'SMS, Viber and email',
                subtitle: messagingStatus ?? 'Accounts, reminders and wording',
                builder: (_) => const NotificationSettingsScreen(),
                // The route or the SIM may have changed while it was open.
                onReturn: () => ref
                  ..invalidate(smsModemDevicesProvider)
                  ..invalidate(smsSendingStatusProvider),
              ),
            ],
          ),
        _Section(
          title: 'Preferences',
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Brand.spaceMd,
                vertical: Brand.spaceSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Appearance', style: theme.textTheme.titleSmall),
                  const SizedBox(height: Brand.spaceXs),
                  SegmentedButton<ThemeMode>(
                    key: const ValueKey<String>('theme-mode-selector'),
                    showSelectedIcon: false,
                    segments: <ButtonSegment<ThemeMode>>[
                      for (final ThemeMode m in ThemeMode.values)
                        ButtonSegment<ThemeMode>(
                          value: m,
                          label: Text(themeModeLabel(m)),
                        ),
                    ],
                    selected: <ThemeMode>{mode},
                    // Applies immediately and is written afterwards, so the
                    // screen never waits on a disk write to change colour.
                    onSelectionChanged: (Set<ThemeMode> next) =>
                        ref.read(themeModeProvider.notifier).set(next.first),
                  ),
                  const SizedBox(height: Brand.spaceXs),
                  Text(
                    mode == ThemeMode.system
                        ? "Follows this phone's setting."
                        : 'Stays ${themeModeLabel(mode).toLowerCase()} whatever the phone is set to.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (canManageOrgProfile)
              _NavRow(
                key: const ValueKey<String>('settings-preferences'),
                icon: Icons.tune_outlined,
                title: 'Gym preferences',
                subtitle: 'Cancellation window and language',
                builder: (_) => const PreferencesScreen(),
              ),
          ],
        ),
        // Reachable from inside the app, not only from the store listing.
        // Apple has required an in-app route to account deletion since 2022
        // for anything that creates an account, and a support URL that only
        // exists in App Store Connect is a URL the person holding the phone
        // cannot use.
        const _Section(
          title: 'Legal and support',
          children: <Widget>[
            _LinkTile(
              key: ValueKey<String>('settings-privacy'),
              icon: Icons.privacy_tip_outlined,
              label: 'Privacy policy',
              url: privacyPolicyUrl,
            ),
            _LinkTile(
              key: ValueKey<String>('settings-terms'),
              icon: Icons.description_outlined,
              label: 'Terms of use',
              url: termsUrl,
            ),
            _LinkTile(
              key: ValueKey<String>('settings-support'),
              icon: Icons.help_outline,
              label: 'Support',
              subtitle: 'Questions and problems',
              url: supportUrl,
            ),
            _LinkTile(
              key: ValueKey<String>('settings-delete-account'),
              icon: Icons.person_remove_outlined,
              label: 'Delete my account',
              // Accounts here are created by the gym, not by self-signup, so
              // deletion is a request with consequences for the gym's own
              // records -- the page says what happens before anything is
              // destroyed.
              subtitle: 'How to remove your data',
              url: deleteAccountUrl,
            ),
          ],
        ),
        const _Section(title: 'App', children: <Widget>[AppVersionTile()]),
      ],
    );
  }
}

/// A titled group of rows on one tinted surface.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: Brand.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(Brand.spaceXs),
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Material(
            color: scheme.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Brand.radiusMedium),
            ),
            child: Column(
              children: <Widget>[
                for (var i = 0; i < children.length; i++) ...<Widget>[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: Brand.spaceMd,
                      endIndent: Brand.spaceMd,
                      color: scheme.outlineVariant,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A row's second line, never a second wrapped one.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
}

/// One row that opens another settings screen.
class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.builder,
    this.onReturn,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final WidgetBuilder builder;

  /// Run once the pushed screen has been left.
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      leading: Icon(icon),
      title: Text(title, style: Theme.of(context).textTheme.bodyLarge),
      subtitle: _OneLine(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: builder));
        if (context.mounted) onReturn?.call();
      },
    );
  }
}

/// One row that opens a hosted page in the phone's browser.
///
/// External, not an in-app web view: these are documents a person may want to
/// keep, print or send on, and a review engineer opening them should land in
/// a real browser with a URL bar.
class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.icon,
    required this.label,
    required this.url,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final String url;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      leading: Icon(icon),
      title: Text(label, style: Theme.of(context).textTheme.bodyLarge),
      subtitle: subtitle == null ? null : _OneLine(subtitle!),
      trailing: const Icon(Icons.open_in_new, size: 18),
      onTap: () => unawaited(_open(context)),
    );
  }

  Future<void> _open(BuildContext context) async {
    // A phone with no browser that will take the URL is rare and not
    // hypothetical -- a locked-down work profile does it -- and silently
    // doing nothing on a tap is how a person concludes the app is broken.
    final bool opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    ).catchError((Object _) => false);

    if (!opened && context.mounted) {
      showFailureSnackBar(
        context,
        AppFailure(
          FailureKind.unknown,
          'Could not open $url. Copy it into a browser.',
        ),
      );
    }
  }
}
