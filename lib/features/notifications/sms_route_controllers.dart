// The read side of the SIM route: which readers carry a SIM, and what the
// route banner has to say.
//
// Two providers rather than one because they have different readers. The log
// wants the reader *names* (any staff who can see the log, so a "Via SIM" row
// can say which reader it sat in), and the banner wants the whole status -- and
// the banner is owner-only, because the second half of its answer comes from
// `notification_providers`, which RLS empties for everyone else. A manager's
// empty list would read as "no gateway", which is exactly the false claim
// `notification_log_screen.dart` has always declined to make; the widget gates
// on `configureNotifications` before it ever asks.
//
// Widgets call controllers; controllers call repositories (PLANNING.md §6).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_modem_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// "Now", for judging whether a modem has been heard from in the last three
/// minutes. A provider so a test can say what time it is.
final Provider<DateTime Function()> smsRouteClockProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);

/// Every device carrying a SIM, with its latest report. Readable by any staff.
final FutureProvider<List<SmsModemDevice>> smsModemDevicesProvider =
    FutureProvider.autoDispose<List<SmsModemDevice>>(
      (Ref ref) => ref.watch(smsModemRepositoryProvider).listSmsModemDevices(),
    );

/// Reader id → name, for the rows a SIM sent. Empty while loading or if the
/// read failed: a row then says "Via SIM" and no more, which is true, rather
/// than the log failing over a label.
final Provider<Map<String, String>> smsModemNamesProvider =
    Provider.autoDispose<Map<String, String>>((Ref ref) {
      final List<SmsModemDevice> devices =
          ref.watch(smsModemDevicesProvider).value ?? const <SmsModemDevice>[];
      return <String, String>{
        for (final SmsModemDevice device in devices) device.id: device.name,
      };
    });

/// Which route SMS takes for this org and whether it can send -- what the
/// banner above the log says. **Owner-only**: see the header.
///
/// Null for a session with no org claim. A failure to read the gateways
/// surfaces as the provider's error, not as a made-up status; the banner draws
/// nothing for it (the console's "never take the page down") but the error is
/// still there for anything that wants it.
final FutureProvider<SmsSendingStatus?> smsSendingStatusProvider =
    FutureProvider.autoDispose<SmsSendingStatus?>((Ref ref) async {
      final String? orgId = ref.watch(claimsProvider)?.orgId;
      if (orgId == null) return null;

      final NotificationsRepository repository = ref.watch(
        notificationsRepositoryProvider,
      );
      final List<NotificationProvider> providers = await repository
          .listNotificationProviders();

      // `.catch(() => [])` in the console: a failed device read is the same as
      // having none, for a hint.
      List<SmsModemDevice> modems;
      try {
        modems = await ref.watch(smsModemDevicesProvider.future);
      } catch (_) {
        modems = const <SmsModemDevice>[];
      }

      final DateTime now = ref.watch(smsRouteClockProvider)();
      return repository.getSmsSendingStatus(
        orgId,
        providers: providers,
        modems: modems,
        simOnline: anySimOnline(modems, now),
      );
    });
