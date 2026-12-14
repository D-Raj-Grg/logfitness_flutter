// The reason picker in the delivery log's filter sheet.
//
// What it must offer: every reason the database can hold, including the PIN
// and invite events the server writes. What it must never offer: `unknown`, the
// stand-in for a value this build cannot name -- picking it would filter on
// the word "unknown", which the server would answer with an error.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides list
// stays an untyped literal (TASKS.md, Discovered, 2026-09-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/notifications/widgets/notification_filter_sheet.dart';
import 'package:logfitness_flutter/features/staff/branch_scope.dart';

void main() {
  testWidgets('the reason picker lists every real reason and never unknown', (
    WidgetTester tester,
  ) async {
    // Tall enough that the sheet's list builds all 18 rows rather than the
    // handful that fit a default 600px test surface.
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          branchScopeProvider.overrideWithValue(
            const BranchScope(
              options: <String>['branch-1'],
              selectedBranchId: 'branch-1',
              isOrgWide: false,
            ),
          ),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: TextButton(
                onPressed: () => showNotificationFilterSheet(context),
                child: const Text('open filters'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open filters'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('notification-filter-event')),
    );
    await tester.pumpAndSettle();

    // The "no filter" row plus one per real reason.
    for (final NotificationEvent event in NotificationEvent.selectable) {
      expect(
        find.byKey(ValueKey<Object?>(event)),
        findsOneWidget,
        reason: event.wire,
      );
    }
    expect(
      find.byKey(ValueKey<Object?>(NotificationEvent.unknown)),
      findsNothing,
    );
    expect(find.text('Other'), findsNothing);
    expect(find.text(kEveryReasonLabel), findsWidgets);

    // The new ones read as the console words them.
    expect(find.text('App PIN reset'), findsOneWidget);
    expect(find.text('App invite — iPhone link'), findsOneWidget);
    expect(find.text('App invite — Android link'), findsOneWidget);
  });
}
