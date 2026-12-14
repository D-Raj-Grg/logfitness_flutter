// Which gateways an owner may connect from the phone.
//
// `device_sim` is a gym phone running the SIM gateway app, set up from the
// console; it is not a gateway account an owner can create here. `unknown` is
// this build's stand-in for a gateway a newer server names. Neither may be
// offered, because saving either would send a value the server refuses (or,
// for `unknown`, a word that never meant anything).
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/settings/notifications/gateway_form.dart';

void main() {
  test('no channel offers the SIM or an unknown gateway', () {
    for (final MapEntry<NotificationChannel, List<GatewayChoice>> entry
        in kGatewayChoices.entries) {
      final Set<NotificationProviderKind> offered = <NotificationProviderKind>{
        for (final GatewayChoice choice in entry.value) choice.value,
      };
      expect(
        offered,
        isNot(contains(NotificationProviderKind.deviceSim)),
        reason: '${entry.key.wire} offers the SIM',
      );
      expect(
        offered,
        isNot(contains(NotificationProviderKind.unknown)),
        reason: '${entry.key.wire} offers unknown',
      );
    }
  });
}
