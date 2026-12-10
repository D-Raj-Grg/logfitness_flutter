// The side menu's badge counts stay current (fix round 1 of Tasks 4.1-4.3):
// they are re-read when the app comes back to the foreground (b) and on a
// slow poll while it is in the foreground (c), for both badges that exist --
// Requests and Visitors -- through one mechanism. Trigger (a), the menu
// opening, is exercised against the real shell in `staff_shell_test.dart`.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/features/requests/requests_controller.dart';
import 'package:logfitness_flutter/features/staff/staff_badge_refresh.dart';

import 'badge_test_fakes.dart';

/// Watches both badges, as the shell does, under a refresher.
Future<void> _pump(WidgetTester tester, BadgeReads reads) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...badgeOverrides(reads),
        staffBadgeRefreshIntervalProvider.overrideWithValue(
          const Duration(minutes: 2),
        ),
      ],
      child: MaterialApp(
        home: StaffBadgeRefresher(
          child: Consumer(
            builder: (BuildContext context, WidgetRef ref, _) => Text(
              'requests ${requestsBadge(ref)} visitors ${visitorsBadge(ref)}',
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _background(WidgetTester tester) {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
}

void _resume(WidgetTester tester) {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

void main() {
  testWidgets('both badges are read, and the Requests one is the sum', (
    tester,
  ) async {
    final reads = BadgeReads();
    await _pump(tester, reads);

    expect(find.text('requests 3 visitors 4'), findsOneWidget);
    expect(reads.renewals, 1);
    expect(reads.visitors, 1);
  });

  testWidgets('(c) the slow poll re-reads both every two minutes', (
    tester,
  ) async {
    final reads = BadgeReads();
    await _pump(tester, reads);

    await tester.pump(const Duration(minutes: 1));
    expect(reads.renewals, 1, reason: 'not before the interval');

    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(reads.renewals, 2);
    expect(reads.pins, 2);
    expect(reads.visitors, 2);
  });

  testWidgets('(b) the poll stops in the background; resume reads at once', (
    tester,
  ) async {
    final reads = BadgeReads();
    await _pump(tester, reads);

    _background(tester);
    await tester.pump();
    final StaffBadgeRefresherState state = tester.state(
      find.byType(StaffBadgeRefresher),
    );
    expect(state.isPolling, isFalse);
    await tester.pump(const Duration(minutes: 10));
    expect(reads.renewals, 1);
    expect(reads.visitors, 1);

    _resume(tester);
    await tester.pump();
    await tester.pump();
    expect(reads.renewals, 2);
    expect(reads.visitors, 2);
    expect(state.isPolling, isTrue);
  });

  testWidgets('the poll is cancelled with the shell', (tester) async {
    final reads = BadgeReads();
    await _pump(tester, reads);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 10));

    expect(reads.renewals, 1);
  });
}
