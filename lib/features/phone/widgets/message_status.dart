// One outbound message's state, as a phone would show it: a clock while it
// waits, one tick once it left, two once the network reported it delivered, a
// cross for a failure -- and, for a failure, the reason.
//
// Mirrors `components/phone/message-status.tsx` case for case. The console puts
// the reason in a tooltip; a touch screen has no hover, so here it is a line of
// text under the bubble.
//
// `skipped` and `cancelled` are not failures (the same call as
// `notification_status_badge.dart`, and the console's): the gym deliberately did
// not send, and painting it red sends somebody hunting a fault that is not there.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';

/// What to draw for one message's state.
class PhoneStatusLook {
  const PhoneStatusLook({
    required this.icon,
    required this.label,
    this.isProblem = false,
    this.detail,
  });

  /// Null for a message that was not sent at all and wants no glyph.
  final IconData? icon;

  /// Always set: the words, for a screen reader and for a failure.
  final String label;

  /// Only the states that are actually wrong: `failed`, and a delivery report
  /// that says the phone never got it.
  final bool isProblem;

  /// Why, when the server said.
  final String? detail;
}

/// The look of [message]. Public so the whole table can be tested without a
/// widget tree.
PhoneStatusLook phoneStatusLook(PhoneOutboundMessage message) {
  switch (message.status) {
    case NotificationStatus.queued:
      return const PhoneStatusLook(
        icon: Icons.schedule,
        label: 'Waiting to send',
      );
    case NotificationStatus.sending:
      return const PhoneStatusLook(icon: Icons.schedule, label: 'Sending');
    case NotificationStatus.failed:
      return PhoneStatusLook(
        icon: Icons.close,
        label: 'Failed',
        isProblem: true,
        detail: message.lastError,
      );
    case NotificationStatus.cancelled:
      return const PhoneStatusLook(icon: Icons.block, label: 'Cancelled');
    case NotificationStatus.skipped:
      return PhoneStatusLook(
        icon: null,
        label: message.lastError == 'opted out'
            ? 'Skipped: opted out'
            : 'Not sent${message.lastError == null ? '' : ': ${message.lastError}'}',
      );
    case NotificationStatus.sent:
      return switch (message.deliveryStatus) {
        PhoneDeliveryStatus.delivered => const PhoneStatusLook(
          icon: Icons.done_all,
          label: 'Delivered',
        ),
        PhoneDeliveryStatus.failed => PhoneStatusLook(
          icon: Icons.close,
          label: 'Not delivered',
          isProblem: true,
          detail:
              message.lastError ??
              'The network could not deliver it to the phone.',
        ),
        _ => const PhoneStatusLook(icon: Icons.done, label: 'Sent'),
      };
  }
}

class MessageStatus extends StatelessWidget {
  const MessageStatus({required this.message, super.key});

  final PhoneOutboundMessage message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PhoneStatusLook look = phoneStatusLook(message);
    final Color color = look.isProblem
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;
    final TextStyle? style = theme.textTheme.labelSmall?.copyWith(color: color);

    // A tick on its own is how a chat app says "sent"; its words are for the
    // reader that cannot see it, and for a problem, which must be read.
    final bool showLabel = look.isProblem || look.icon == null;

    return Semantics(
      label: look.label,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (look.icon != null) Icon(look.icon, size: 14, color: color),
            if (look.icon != null && showLabel) const SizedBox(width: 4),
            if (showLabel) Flexible(child: Text(look.label, style: style)),
          ],
        ),
      ),
    );
  }
}
