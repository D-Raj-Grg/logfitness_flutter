// How many SMS nobody has read and calls nobody has seen -- the number on the
// Phone entry in the side menu and on the tabs of the Phone screen.
//
// The Dart side of the console's sidebar badge (`phoneUnreadCounts` in
// `lib/db/phone.ts`, shown by the app shell). One round trip, two counts.
//
// NOT POLLED FROM HERE. The parallel-programme rule is that a 45 s timer runs
// only while its destination is the one on screen and the app is resumed
// (`active_staff_destination.dart`), so nothing in this file has a timer. Who
// reads it, and when it is read again:
//
//   - the shell's menu button watches it (through [phoneBadge]) for the dot
//     that says a hidden destination has something waiting, and the side menu
//     watches it for the number -- so it is read at launch and then held;
//   - `PhoneInboxScreen`, mounted for as long as Phone is offered, invalidates
//     it when the desk moves to another screen and when the app comes back;
//   - while the Phone screen is on show its poller invalidates it every 45 s;
//   - a send, a thread marked read and calls marked seen invalidate it.
//
// Auto-disposed all the same: when nothing watches it, it is gone, and the next
// look reads afresh.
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
