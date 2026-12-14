// The Check-in destination: the counter's console ("Today") and the attendance
// log ("History").
//
// Each half keeps its own gate -- `checkIn` for Today, `viewCheckIns` for
// History -- and a role holding only one gets that one with no tab strip. Each
// is built when first opened and stays mounted, so a half-typed search and a
// picked date range survive a switch.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/features/attendance/check_in_history_screen.dart';
import 'package:logfitness_flutter/features/attendance/check_in_screen.dart';
import 'package:logfitness_flutter/features/staff/lazy_indexed_stack.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';

const Key checkInTodayTabKey = Key('checkin-tab-today');
const Key checkInHistoryTabKey = Key('checkin-tab-history');

class CheckInDestination extends ConsumerWidget {
  const CheckInDestination({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Set<StaffCapability> capabilities = ref.watch(
      staffCapabilitiesProvider,
    );
    if (!capabilities.contains(StaffCapability.viewCheckIns)) {
      return const CheckInScreen();
    }
    if (!capabilities.contains(StaffCapability.checkIn)) {
      return const CheckInHistoryScreen();
    }

    final CheckInTab tab = ref.watch(checkInTabProvider);
    return DefaultTabController(
      length: CheckInTab.values.length,
      initialIndex: tab.index,
      child: Column(
        children: <Widget>[
          TabBar(
            onTap: (int index) => ref
                .read(checkInTabProvider.notifier)
                .select(CheckInTab.values[index]),
            tabs: const <Widget>[
              Tab(key: checkInTodayTabKey, text: 'Today'),
              Tab(key: checkInHistoryTabKey, text: 'History'),
            ],
          ),
          Expanded(
            // No swipe: only a tap changes tab, so what is on screen and
            // [checkInTabProvider] cannot disagree.
            child: LazyIndexedStack(
              index: tab.index,
              children: const <Widget>[
                CheckInScreen(key: ValueKey<CheckInTab>(CheckInTab.today)),
                CheckInHistoryScreen(
                  key: ValueKey<CheckInTab>(CheckInTab.history),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
