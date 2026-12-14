import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/retry_policy.dart';
import 'package:logfitness_flutter/features/common/async_value_view.dart';
import 'package:logfitness_flutter/features/common/failure_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _refusal = PostgrestException(message: 'no', code: '42501');

void main() {
  test('nothing the server answered is retried', () {
    expect(appRetry(0, _refusal), isNull);
    expect(
      appRetry(0, const PostgrestException(message: 'bad', code: '23514')),
      isNull,
    );
    expect(appRetry(0, const AuthException('expired')), isNull);
    expect(appRetry(0, StateError('a bug')), isNull);
  });

  test('a lost connection is retried twice, quickly', () {
    const SocketException offline = SocketException('no route');
    expect(appRetry(0, offline), lessThan(const Duration(seconds: 1)));
    expect(appRetry(1, offline), lessThan(const Duration(seconds: 2)));
    expect(appRetry(2, offline), isNull);
  });

  testWidgets('a failure still being retried is shown, not a spinner', (
    WidgetTester tester,
  ) async {
    var reads = 0;
    final provider = FutureProvider<int>((ref) async {
      reads++;
      throw const SocketException('no route');
    });
    await tester.pumpWidget(
      ProviderScope(
        retry: appRetry,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => AsyncValueView<int>(
              value: ref.watch(provider),
              data: (int n) => Text('$n'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(failureViewKey), findsOneWidget);
    expect(find.byKey(asyncLoadingKey), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(reads, 3);
    expect(find.byKey(failureViewKey), findsOneWidget);
  });
}
