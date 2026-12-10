// A member's app PIN from the desk (Task 4.2).
//
// The load-bearing test is Review Focus 5: a generated PIN is shown once and
// then gone -- from the screen and from provider state -- when the sheet
// closes or the app goes to the background, and reopening shows "PIN set
// <date>" only. The rest pins the console's custom-PIN rule, the verbatim
// refusals, and that a trainer never sees a PIN control.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/member_pin.dart';
import 'package:logfitness_flutter/data/members/member_pin_repository.dart';
import 'package:logfitness_flutter/data/requests/pin_reset_requests_repository.dart';
import 'package:logfitness_flutter/features/members/member_pin_controller.dart';
import 'package:logfitness_flutter/features/members/member_pin_sheet.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String _generated = '482913';

class _FakePinRepository implements MemberPinRepository {
  MemberPinStatus status = const MemberPinStatus();
  Object? setError;
  bool generateNothing = false;
  final List<String?> setCalls = <String?>[];
  int clearCalls = 0;

  @override
  Future<MemberPinStatus> getMemberPinStatus(String memberId) async => status;

  @override
  Future<String?> setMemberPin({required String memberId, String? pin}) async {
    if (setError != null) throw setError!;
    setCalls.add(pin);
    status = MemberPinStatus(hasPin: true, setAt: DateTime.utc(2026, 12, 9, 6));
    return pin == null && !generateNothing ? _generated : null;
  }

  @override
  Future<bool> clearMemberPin(String memberId) async {
    clearCalls++;
    final bool had = status.hasPin;
    status = const MemberPinStatus();
    return had;
  }
}

class _FakePinResetRepository implements PinResetRequestsRepository {
  Object? error;
  int calls = 0;

  @override
  Future<String> sendMemberPinSms(String memberId) async {
    calls++;
    if (error != null) throw error!;
    return '98172xxxxx';
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required _FakePinRepository pins,
  _FakePinResetRepository? resets,
  Set<StaffCapability> capabilities = const <StaffCapability>{
    StaffCapability.managePins,
  },
  String? phone = '9800000000',
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        memberPinRepositoryProvider.overrideWithValue(pins),
        pinResetRequestsRepositoryProvider.overrideWithValue(
          resets ?? _FakePinResetRepository(),
        ),
        staffCapabilitiesProvider.overrideWithValue(capabilities),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: ListView(
            children: <Widget>[
              MemberPinTile(
                memberId: 'm-1',
                fullName: 'Sita Rai',
                phone: phone,
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(ListView)));
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey<String>('member-pin-tile')));
  await tester.pumpAndSettle();
}

void main() {
  group('Review Focus 5: a generated PIN is shown once', () {
    testWidgets('gone from screen and state when the sheet closes', (
      tester,
    ) async {
      final pins = _FakePinRepository();
      final container = await _pump(tester, pins: pins);
      expect(find.textContaining('No PIN'), findsOneWidget);

      await _open(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('member-pin-generate')),
      );
      await tester.pumpAndSettle();

      expect(find.text('New PIN for Sita Rai'), findsOneWidget);
      expect(find.text(_generated), findsOneWidget);
      expect(find.text('Copy PIN'), findsOneWidget);
      expect(pins.setCalls, <String?>[null]);

      // A stray tap on the barrier does not lose a PIN shown once.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text(_generated), findsOneWidget);

      // Nor a drag: the sheet is not draggable, so a swipe while reading the
      // PIN out cannot close it (a drag would pop past PopScope).
      await tester.drag(
        find.text('New PIN for Sita Rai'),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
      expect(find.text(_generated), findsOneWidget);
      expect(find.text('New PIN for Sita Rai'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('member-pin-done')));
      await tester.pumpAndSettle();

      expect(find.text(_generated), findsNothing);
      // The only holder of the PIN was the sheet's provider, and it is gone.
      expect(container.exists(memberPinSheetProvider('m-1')), isFalse);

      // Reopening shows the status, never the PIN.
      expect(find.textContaining('PIN set 09 Dec 2026'), findsOneWidget);
      await _open(tester);
      expect(find.text('Sita Rai · PIN set 09 Dec 2026'), findsOneWidget);
      expect(find.text(_generated), findsNothing);
      expect(container.read(memberPinSheetProvider('m-1')).pin, isNull);
    });

    testWidgets('gone when the app goes to the background', (tester) async {
      final pins = _FakePinRepository();
      final container = await _pump(tester, pins: pins);
      await _open(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('member-pin-generate')),
      );
      await tester.pumpAndSettle();
      expect(find.text(_generated), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text(_generated), findsNothing);
      expect(container.read(memberPinSheetProvider('m-1')).pin, isNull);
      expect(find.text('Sita Rai · PIN set 09 Dec 2026'), findsOneWidget);
    });

    test('the sheet state never prints the PIN', () {
      const state = MemberPinSheetState(
        view: MemberPinView.reveal,
        pin: _generated,
      );
      expect(state.toString(), isNot(contains(_generated)));
      expect(state.toString(), contains('hidden'));
    });
  });

  group('custom PIN', () {
    testWidgets('only exactly six digits can be saved', (tester) async {
      final pins = _FakePinRepository();
      await _pump(tester, pins: pins);
      await _open(tester);
      await tester.tap(find.byKey(const ValueKey<String>('member-pin-custom')));
      await tester.pumpAndSettle();

      final confirm = find.byKey(const ValueKey<String>('member-pin-confirm'));
      await tester.enterText(
        find.byKey(const ValueKey<String>('member-pin-custom-field')),
        '12345',
      );
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

      // Letters never reach the field, and a seventh digit is cut off.
      await tester.enterText(
        find.byKey(const ValueKey<String>('member-pin-custom-field')),
        '12a34567',
      );
      await tester.pump();
      expect(find.text('123456'), findsOneWidget);

      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(pins.setCalls, <String?>['123456']);
      expect(find.text('PIN set.'), findsOneWidget);
    });

    test(
      'the controller refuses a malformed PIN without a round trip',
      () async {
        final pins = _FakePinRepository();
        final container = ProviderContainer(
          overrides: [memberPinRepositoryProvider.overrideWithValue(pins)],
        );
        addTearDown(container.dispose);
        container.listen(memberPinSheetProvider('m-1'), (_, _) {});

        final outcome = await container
            .read(memberPinSheetProvider('m-1').notifier)
            .setCustom('12345');

        expect(outcome, isA<MemberPinFailed>());
        expect(
          container.read(memberPinSheetProvider('m-1')).error,
          'Exactly 6 digits',
        );
        expect(pins.setCalls, isEmpty);
      },
    );

    testWidgets("the server's own sentence is shown as written", (
      tester,
    ) async {
      final pins = _FakePinRepository()
        ..setError = const PostgrestException(
          message:
              "This member's app account is also a staff login; a PIN cannot "
              'be set',
          code: '42501',
        );
      await _pump(tester, pins: pins);
      await _open(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('member-pin-generate')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          "This member's app account is also a staff login; a PIN cannot be "
          'set',
        ),
        findsOneWidget,
      );
      expect(find.text('New PIN for Sita Rai'), findsNothing);
    });
  });

  test('a response without a PIN is a failure, not an empty reveal', () async {
    final pins = _FakePinRepository()..generateNothing = true;
    final container = ProviderContainer(
      overrides: [memberPinRepositoryProvider.overrideWithValue(pins)],
    );
    addTearDown(container.dispose);
    container.listen(memberPinSheetProvider('m-1'), (_, _) {});

    final outcome = await container
        .read(memberPinSheetProvider('m-1').notifier)
        .generate();

    expect(outcome, isA<MemberPinFailed>());
    final state = container.read(memberPinSheetProvider('m-1'));
    expect(state.view, MemberPinView.menu);
    expect(state.error, 'The PIN could not be set.');
  });

  group('SMS and remove', () {
    testWidgets('a text says where it went, never the PIN', (tester) async {
      final resets = _FakePinResetRepository();
      await _pump(tester, pins: _FakePinRepository(), resets: resets);
      await _open(tester);
      await tester.tap(find.byKey(const ValueKey<String>('member-pin-sms')));
      await tester.pumpAndSettle();

      expect(find.text('Send Sita Rai a new PIN?'), findsOneWidget);
      expect(
        find.text('Text a new PIN to 9800000000? Their old PIN stops working.'),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('member-pin-confirm')),
      );
      await tester.pumpAndSettle();

      expect(resets.calls, 1);
      expect(
        find.text(
          'New PIN queued by SMS to 98172xxxxx. If it does not arrive, it '
          'shows up again under Member requests.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('no phone on the record: no SMS button, and why', (
      tester,
    ) async {
      await _pump(tester, pins: _FakePinRepository(), phone: '');
      await _open(tester);

      final sms = find.byKey(const ValueKey<String>('member-pin-sms'));
      expect(tester.widget<OutlinedButton>(sms).onPressed, isNull);
      expect(find.textContaining(kMemberPinNoPhoneHint), findsWidgets);
    });

    testWidgets('Remove PIN is offered only when there is one', (tester) async {
      final pins = _FakePinRepository()
        ..status = MemberPinStatus(
          hasPin: true,
          setAt: DateTime.utc(2026, 12, 9, 6),
        );
      await _pump(tester, pins: pins);
      await _open(tester);

      await tester.tap(find.byKey(const ValueKey<String>('member-pin-remove')));
      await tester.pumpAndSettle();
      expect(find.text("Remove Sita Rai's PIN?"), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('member-pin-confirm')),
      );
      await tester.pumpAndSettle();

      expect(pins.clearCalls, 1);
      expect(find.text('PIN removed.'), findsOneWidget);
      expect(find.textContaining('No PIN'), findsOneWidget);
    });

    testWidgets('a locked member says until when', (tester) async {
      final pins = _FakePinRepository()
        ..status = MemberPinStatus(
          hasPin: true,
          lockedUntil: DateTime.utc(2026, 12, 10, 6, 15),
        );
      await _pump(tester, pins: pins);

      expect(
        find.textContaining('Locked until 10 Dec 2026, 12:00'),
        findsOneWidget,
      );
    });
  });

  testWidgets('a trainer sees no PIN control', (tester) async {
    await _pump(
      tester,
      pins: _FakePinRepository(),
      capabilities: const <StaffCapability>{StaffCapability.manageOwnClasses},
    );

    expect(find.byKey(const ValueKey<String>('member-pin-tile')), findsNothing);
    expect(find.text('Member app PIN'), findsNothing);
  });
}
