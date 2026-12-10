// How many SMS nobody has read and calls nobody has seen -- the number on the
// Phone entry in the side menu and on the tabs of the Phone screen.
//
// The Dart side of the console's sidebar badge (`phoneUnreadCounts` in
// `lib/db/phone.ts`, shown by the app shell). One round trip, two counts.
//
// NOT POLLED FROM HERE. The parallel-programme rule is that a 45 s timer runs
// only while its destination is the one on screen and the app is resumed
// (`active_staff_destination.dart`), so nothing in this file has a timer. The
// provider is auto-disposed, and what that buys is the freshness a badge needs
// without a background poll:
//
//   - while the menu is open it is watched by the badge hook, so opening the
//     menu fetches the count if nobody else is holding it;
//   - while the Phone screen is on show it is watched by that screen, whose
//     own poller refreshes it every 45 s;
//   - anywhere else nothing watches it, so it is gone, and the next look
//     fetches again.
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show WidgetRef;

import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

part 'phone_unread_controller.g.dart';

/// The id of the Phone entry in `staffDestinations`. One constant so the entry,
/// the badge and the pollers gated on "is Phone on screen" cannot drift.
const String kPhoneDestinationId = 'phone';

@riverpod
Future<PhoneUnreadCounts> phoneUnread(Ref ref) {
  return ref.watch(phoneRepositoryProvider).phoneUnreadCounts();
}

/// [StaffDestination.badge] for Phone: unread SMS plus unseen calls.
///
/// Null -- no badge, and no request -- for a role that is not offered Phone, so
/// a hook handed to a list it should not be in cannot make a front desk's phone
/// call an RPC that would refuse it. While the count is loading, or if it could
/// not be read, the last known value stands (`AsyncValue.value`), and with none
/// there is nothing to show: a badge that failed to load is not a zero.
int? phoneBadge(WidgetRef ref) {
  final bool offered = ref
      .watch(staffCapabilitiesProvider)
      .contains(StaffCapability.usePhone);
  if (!offered) return null;
  return ref.watch(phoneUnreadProvider).value?.total;
}
