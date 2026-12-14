// The Messaging row's one line: SMS from the sending status (the SIM counts),
// Viber and email from the gateway rows.
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/settings/notifications/notification_settings_controllers.dart';
import 'package:logfitness_flutter/features/settings/settings_screen.dart';

NotificationProvider _row(
  NotificationChannel channel,
  NotificationProviderKind kind,
) => NotificationProvider(
  id: kind.name,
  orgId: 'o1',
  channel: channel,
  provider: kind,
  isActive: true,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

GatewaySettings _settings([
  List<NotificationProvider> rows = const <NotificationProvider>[],
]) => GatewaySettings(
  rows: rows,
  hasToken: <String, bool>{for (final r in rows) r.id: true},
);

SmsSendingStatus _sms(
  SmsRoute route, {
  bool canSend = true,
  bool offline = false,
}) => SmsSendingStatus(
  route: route,
  canSend: canSend,
  simConfigured: route == SmsRoute.sim && canSend,
  simOffline: offline,
);

void main() {
  test('a SIM gym is set up', () {
    expect(
      messagingStatusLine(_settings(), _sms(SmsRoute.sim)),
      'SMS through the SIM',
    );
    expect(
      messagingStatusLine(_settings(), _sms(SmsRoute.sim, offline: true)),
      'SMS through the SIM, offline',
    );
    expect(
      messagingStatusLine(_settings(), _sms(SmsRoute.sim, canSend: false)),
      'No SIM enabled',
    );
  });

  test('a gateway is named, and email appended', () {
    final settings = _settings(<NotificationProvider>[
      _row(NotificationChannel.sms, NotificationProviderKind.sparrowSms),
      _row(NotificationChannel.email, NotificationProviderKind.resendEmail),
    ]);
    expect(
      messagingStatusLine(settings, _sms(SmsRoute.gateway)),
      'SMS through Sparrow SMS · Email connected',
    );
  });

  test('nothing connected', () {
    expect(
      messagingStatusLine(_settings(), _sms(SmsRoute.gateway, canSend: false)),
      'Not set up',
    );
    expect(messagingStatusLine(_settings(), null), isNull);
  });
}
