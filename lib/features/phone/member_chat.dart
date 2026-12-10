// "Message" for a member: a two-way SMS chat on the Phone thread when replies
// can come back to this person, otherwise the one-way send.
//
// A chat needs all of:
//   - `phone.view` and `phone.reply` on an owner or manager (`phone_thread`,
//     `phone_send`: `phone_staff_org()` plus the permission guards);
//   - the gym's SMS route being `sim` with an enabled modem -- a gateway
//     cannot receive, and `phone_send` itself does not check the route;
//   - a Nepali mobile on the record, which is the thread key and what an
//     inbound SMS is filed under (`normalise_msisdn`).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_flutter/data/notifications/notification_previews.dart';
import 'package:logfitness_flutter/data/notifications/notification_provider.dart';
import 'package:logfitness_flutter/data/notifications/notifications_repository.dart';
import 'package:logfitness_flutter/data/notifications/sms_route.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';
import 'package:logfitness_flutter/features/notifications/member_message_sheet.dart';
import 'package:logfitness_flutter/features/notifications/sms_route_controllers.dart';
import 'package:logfitness_flutter/features/phone/thread_screen.dart';
import 'package:logfitness_flutter/features/staff/staff_capabilities.dart';
import 'package:logfitness_flutter/supabase/supabase_providers.dart';

/// Whether this account and this gym can hold an SMS conversation. Any doubt
/// (a failed read included) is false: a chat nobody can answer is worse than
/// the one-way send.
final FutureProvider<bool> memberChatProvider =
    FutureProvider.autoDispose<bool>((Ref ref) async {
      try {
        final Set<StaffCapability> capabilities = ref.watch(
          staffCapabilitiesProvider,
        );
        if (!capabilities.contains(StaffCapability.usePhone) ||
            !capabilities.contains(StaffCapability.replyFromPhone)) {
          return false;
        }
        final String? orgId = ref.watch(claimsProvider)?.orgId;
        if (orgId == null) return false;
        final NotificationsRepository repository = ref.watch(
          notificationsRepositoryProvider,
        );
        final List<SmsModemDevice> modems = await ref.watch(
          smsModemDevicesProvider.future,
        );
        // No gateways passed: only the SIM answer is used, and a manager could
        // not read them anyway.
        final SmsSendingStatus status = await repository.getSmsSendingStatus(
          orgId,
          providers: const <NotificationProvider>[],
          modems: modems,
          simOnline: anySimOnline(modems, ref.read(smsRouteClockProvider)()),
        );
        return !status.routeGuessed &&
            status.route == SmsRoute.sim &&
            status.simConfigured &&
            status.canSend;
      } catch (_) {
        return false;
      }
    });

const String kOptOutUnknown =
    'Could not check whether this member accepts messages. Try again.';

/// What "Message" does for one member.
enum MessageWay { chat, oneWay, none }

/// [chat] is [memberChatProvider]'s answer; [canSend] is `members.message`.
MessageWay messageWayFor({
  required String? phone,
  required bool chat,
  required bool canSend,
}) {
  if (normaliseMsisdn(phone) == null) return MessageWay.none;
  if (chat) return MessageWay.chat;
  return canSend ? MessageWay.oneWay : MessageWay.none;
}

/// The texts offered above an empty reply box, signed with [gym]. A plain
/// hyphen, so the SMS stays in the 160-character alphabet.
List<({String label, String text})> quickTexts(String? gym) {
  final String name = gym?.trim() ?? '';
  final String sign = name.isEmpty ? '' : ' - $name';
  return <({String label, String text})>[
    (label: 'Visit reception', text: 'Please visit the reception.$sign'),
    (
      label: 'Plan ending',
      text: 'Your plan is ending soon. Please renew at the reception.$sign',
    ),
  ];
}

/// The "Message" button on a request card. Nothing when there is nothing it
/// could do.
class MemberMessageButton extends ConsumerStatefulWidget {
  const MemberMessageButton({
    required this.memberId,
    required this.fullName,
    required this.phone,
    super.key,
  });

  final String memberId;
  final String fullName;
  final String? phone;

  @override
  ConsumerState<MemberMessageButton> createState() =>
      _MemberMessageButtonState();
}

class _MemberMessageButtonState extends ConsumerState<MemberMessageButton> {
  bool _opening = false;

  bool get _canSend => ref
      .read(staffCapabilitiesProvider)
      .contains(StaffCapability.sendMemberMessage);

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    // Listened to for the length of the read, so it is not disposed under it.
    final ProviderSubscription<Future<bool>> read = ref.listenManual(
      memberChatProvider.future,
      (Future<bool>? _, Future<bool> _) {},
    );
    try {
      final bool chat = await read.read();
      if (!mounted) return;
      MessageWay way = messageWayFor(
        phone: widget.phone,
        chat: chat,
        canSend: _canSend,
      );
      // `phone_send` does not check the opt-out, so it is checked before the
      // chat opens. The one-way sheet says why, or why it could not tell.
      if (way == MessageWay.chat) {
        final bool? optOut = await _optOut();
        if (!mounted) return;
        if (optOut != false) {
          way = _canSend ? MessageWay.oneWay : MessageWay.none;
          if (way == MessageWay.none) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    optOut == true ? kMemberOptOutBlocker : kOptOutUnknown,
                  ),
                ),
              );
          }
        }
      }
      switch (way) {
        case MessageWay.chat:
          await openPhoneThread(
            context,
            normaliseMsisdn(widget.phone)!,
            fromMember: true,
          );
        case MessageWay.oneWay:
          await showMemberMessageSheet(
            context,
            memberId: widget.memberId,
            fullName: widget.fullName,
            initialEvent: NotificationEvent.customMessage,
          );
        case MessageWay.none:
          break;
      }
    } finally {
      read.close();
      _opening = false;
    }
  }

  /// Null when it cannot be read.
  Future<bool?> _optOut() async {
    try {
      final MemberMessagePreview? preview = await ref
          .read(notificationsRepositoryProvider)
          .previewMemberNotification(
            widget.memberId,
            NotificationEvent.customMessage,
          );
      return preview?.optOut;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canSend = ref
        .watch(staffCapabilitiesProvider)
        .contains(StaffCapability.sendMemberMessage);
    // Chat is only asked about here when it is the one thing left to offer.
    final MessageWay way = messageWayFor(
      phone: widget.phone,
      chat: !canSend && (ref.watch(memberChatProvider).value ?? false),
      canSend: canSend,
    );
    if (way == MessageWay.none) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: _open,
      icon: const Icon(Icons.sms_outlined, size: 18),
      label: const Text('Message'),
    );
  }
}
