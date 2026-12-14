// "Message" a member: when it is a chat, when it is one-way, when it is
// nothing; that a quick text only fills the box; and that a thread pushed from
// outside Phone still polls.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so every overrides
// list stays an untyped literal.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/app/theme.dart';
import 'package:logfitness_flutter/data/auth/current_staff.dart';
import 'package:logfitness_flutter/data/notifications/notification_previews.dart';
import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/data/phone/phone_repository.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/features/notifications/member_message_sheet.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/phone/member_chat.dart';
import 'package:logfitness_flutter/features/phone/phone_polling.dart';
import 'package:logfitness_flutter/features/phone/thread_screen.dart';
import 'package:logfitness_flutter/features/phone/widgets/reply_composer.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/features/staff/staff_identity.dart';
import 'package:logfitness_flutter/supabase/app_claims.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

import 'phone_fakes.dart';

const String _number = '9800000000';

class _Route implements NotificationsRepository {
  _Route(this.route);

  /// Null is the `sms_route` read failing.
  final SmsRoute? route;

  @override
  Future<SmsSendingStatus> getSmsSendingStatus(
    String orgId, {
    required List<NotificationProvider> providers,
    required List<SmsModemDevice> modems,
    required bool simOnline,
  }) async => resolveSmsSendingStatus(
    routeAnswer: route?.name,
    canSendAnswer: null,
    providers: providers,
    modems: modems,
    simOnline: simOnline,
  );

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _Preview implements NotificationsRepository {
  _Preview({this.optOut, this.fails = false});

  final bool? optOut;
  final bool fails;

  @override
  Future<MemberMessagePreview?> previewMemberNotification(
    String memberId,
    NotificationEvent event, {
    NotificationChannel channel = NotificationChannel.sms,
  }) async {
    if (fails) throw StateError('preview unreadable');
    return MemberMessagePreview(
      body: 'Hello',
      toAddress: _number,
      subject: null,
      optOut: optOut!,
      reachable: true,
      hasGateway: true,
    );
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// Taps "Message" for an owner at a gym where chat is on.
Future<void> _tapMessage(
  WidgetTester tester,
  _Preview repository, {
  Set<StaffCapability>? capabilities,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        staffCapabilitiesProvider.overrideWithValue(
          capabilities ?? capabilitiesFor(StaffRole.owner),
        ),
        notificationsRepositoryProvider.overrideWithValue(repository),
        memberChatProvider.overrideWith((Ref ref) async => true),
        phoneRepositoryProvider.overrideWithValue(FakePhoneRepository()),
        staffDisplayProvider.overrideWith((Ref ref) async => null),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        home: const Scaffold(
          body: MemberMessageButton(
            memberId: 'member-1',
            fullName: 'Sita',
            phone: _number,
          ),
        ),
      ),
    ),
  );
  // The button waits for the chat answer when it cannot send.
  await tester.pumpAndSettle();
  await tester.tap(find.text('Message'));
  await tester.pumpAndSettle();
}

SmsModemDevice _modem({bool enabled = true}) => SmsModemDevice(
  id: 'd-1',
  name: 'Front door',
  branchId: 'branch-1',
  status: 'active',
  modem: SmsModemStatus(deviceId: 'd-1', enabled: enabled, paused: false),
);

Future<bool> _chat({
  StaffRole role = StaffRole.owner,
  SmsRoute? route = SmsRoute.sim,
  List<SmsModemDevice>? modems,
}) async {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      staffCapabilitiesProvider.overrideWithValue(capabilitiesFor(role)),
      claimsProvider.overrideWithValue(
        AppClaims(
          orgId: 'org-1',
          staffId: 'staff-1',
          staffRole: role,
          branchIds: const <String>['branch-1'],
        ),
      ),
      notificationsRepositoryProvider.overrideWithValue(_Route(route)),
      smsModemDevicesProvider.overrideWith(
        (Ref ref) async => modems ?? <SmsModemDevice>[_modem()],
      ),
    ],
  );
  addTearDown(container.dispose);
  container.listen(memberChatProvider, (_, _) {});
  return container.read(memberChatProvider.future);
}

void main() {
  group('chat is offered', () {
    test(
      'to an owner or manager on the SIM route with an enabled SIM',
      () async {
        expect(await _chat(), isTrue);
        expect(await _chat(role: StaffRole.manager), isTrue);
      },
    );

    test('not to front desk or a trainer', () async {
      expect(await _chat(role: StaffRole.frontDesk), isFalse);
      expect(await _chat(role: StaffRole.trainer), isFalse);
    });

    test('not on the gateway route, where replies cannot come back', () async {
      expect(await _chat(route: SmsRoute.gateway), isFalse);
    });

    test('not when the route could not be read and is only guessed', () async {
      expect(await _chat(route: null), isFalse);
    });

    test('not without an enabled SIM', () async {
      expect(await _chat(modems: <SmsModemDevice>[]), isFalse);
      expect(
        await _chat(modems: <SmsModemDevice>[_modem(enabled: false)]),
        isFalse,
      );
    });
  });

  group('"Message" and the opt-out', () {
    testWidgets('an opted-out member gets the one-way sheet and its blocker', (
      WidgetTester tester,
    ) async {
      await _tapMessage(tester, _Preview(optOut: true));
      expect(find.byType(PhoneThreadScreen), findsNothing);
      expect(find.text(kMemberOptOutBlocker), findsOneWidget);
    });

    testWidgets('an unreadable opt-out does not open the chat', (
      WidgetTester tester,
    ) async {
      await _tapMessage(tester, _Preview(fails: true));
      expect(find.byType(PhoneThreadScreen), findsNothing);
      expect(find.byType(MemberMessageSheet), findsOneWidget);
    });

    testWidgets('without the send permission the tap says why', (
      WidgetTester tester,
    ) async {
      const Set<StaffCapability> phoneOnly = <StaffCapability>{
        StaffCapability.usePhone,
        StaffCapability.replyFromPhone,
      };
      await _tapMessage(
        tester,
        _Preview(optOut: true),
        capabilities: phoneOnly,
      );
      expect(find.byType(MemberMessageSheet), findsNothing);
      expect(find.byType(PhoneThreadScreen), findsNothing);
      expect(find.text(kMemberOptOutBlocker), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await _tapMessage(tester, _Preview(fails: true), capabilities: phoneOnly);
      expect(find.byType(MemberMessageSheet), findsNothing);
      expect(find.text(kOptOutUnknown), findsOneWidget);
    });

    testWidgets('anyone else still gets the chat', (WidgetTester tester) async {
      await _tapMessage(tester, _Preview(optOut: false));
      expect(find.byType(PhoneThreadScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  test('the way depends on the number, the chat and the send permission', () {
    MessageWay way(String? phone, {bool chat = true, bool canSend = true}) =>
        messageWayFor(phone: phone, chat: chat, canSend: canSend);

    expect(way(_number), MessageWay.chat);
    expect(way('+977 98550 74665'), MessageWay.chat);
    expect(way(_number, chat: false), MessageWay.oneWay);
    expect(way(_number, chat: false, canSend: false), MessageWay.none);
    expect(way('056-520000'), MessageWay.none);
    expect(way(null), MessageWay.none);
  });

  testWidgets('a quick text fills the box and sends nothing; the pushed thread '
      'polls with another destination active', (WidgetTester tester) async {
    final FakePhoneRepository phone = FakePhoneRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          staffCapabilitiesProvider.overrideWithValue(
            capabilitiesFor(StaffRole.owner),
          ),
          phoneRepositoryProvider.overrideWithValue(phone),
          staffDisplayProvider.overrideWith(
            (Ref ref) async => const CurrentStaff(
              staffId: 'staff-1',
              orgId: 'org-1',
              orgName: 'LOG Fitness',
              fullName: 'Desk',
              email: 'desk@example.com',
              role: StaffRole.owner,
              branchIds: <String>[],
            ),
          ),
        ],
        child: MaterialApp(
          theme: appLightTheme,
          home: const PhoneThreadScreen(msisdn: _number, fromMember: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Visit reception'));
    await tester.pump();

    final TextField field = tester.widget<TextField>(find.byKey(replyFieldKey));
    expect(field.controller!.text, 'Please visit the reception. - LOG Fitness');
    expect(field.focusNode!.hasFocus, isTrue);
    expect(phone.sent, isEmpty);
    expect(find.text('Visit reception'), findsNothing);

    final int before = phone.count('phoneThread');
    await tester.pump(kPhonePollInterval + const Duration(seconds: 1));
    expect(phone.count('phoneThread'), greaterThan(before));

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
