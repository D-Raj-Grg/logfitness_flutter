// One message in a thread, as a chat bubble: what the number sent on the left,
// what the gym sent on the right.
//
// Mirrors the `Bubble` in `components/phone/thread-view.tsx`. Reminders,
// receipts and announcements share the thread with what a person typed here, so
// an outbound message that is not `custom_message` carries a line saying what
// it was -- otherwise the thread reads as if the desk wrote a dues reminder by
// hand at three in the morning.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/phone/widgets/message_status.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({required this.message, super.key});

  final PhoneMessage message;

  @override
  Widget build(BuildContext context) {
    return switch (message) {
      final PhoneInboundMessage inbound => _Inbound(message: inbound),
      final PhoneOutboundMessage outbound => _Outbound(message: outbound),
    };
  }
}

/// Bubbles are at most this wide, as a share of the thread, so a long message
/// never reaches the opposite edge.
const double _maxWidthFactor = 0.82;

class _Inbound extends StatelessWidget {
  const _Inbound({required this.message});

  final PhoneInboundMessage message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: _maxWidthFactor,
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Brand.spaceMd - 4,
                vertical: Brand.spaceSm,
              ),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(Brand.radiusLarge),
                  topRight: Radius.circular(Brand.radiusLarge),
                  bottomRight: Radius.circular(Brand.radiusLarge),
                  bottomLeft: Radius.circular(Brand.radiusSmall / 2),
                ),
              ),
              child: SelectableText(
                message.body,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
              child: Text(
                '${formatTime(message.at)}'
                '${message.parts > 1 ? ' · ${message.parts} parts' : ''}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Outbound extends StatelessWidget {
  const _Outbound({required this.message});

  final PhoneOutboundMessage message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final PhoneStatusLook look = phoneStatusLook(message);
    final bool muted =
        message.status == NotificationStatus.skipped ||
        message.status == NotificationStatus.cancelled;
    final bool automatic = message.event != NotificationEvent.customMessage;

    final Color background = look.isProblem
        ? scheme.errorContainer.withValues(alpha: 0.4)
        : muted
        ? scheme.surface
        : scheme.primary;
    final Color foreground = look.isProblem || muted
        ? scheme.onSurface
        : scheme.onPrimary;
    final Color caption = look.isProblem || muted
        ? scheme.onSurfaceVariant
        : scheme.onPrimary.withValues(alpha: 0.8);

    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: _maxWidthFactor,
        alignment: Alignment.centerRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Brand.spaceMd - 4,
                vertical: Brand.spaceSm,
              ),
              decoration: BoxDecoration(
                color: background,
                border: look.isProblem
                    ? Border.all(color: scheme.error.withValues(alpha: 0.4))
                    : muted
                    ? Border.all(color: scheme.outlineVariant)
                    : null,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(Brand.radiusLarge),
                  topRight: Radius.circular(Brand.radiusLarge),
                  bottomLeft: Radius.circular(Brand.radiusLarge),
                  bottomRight: Radius.circular(Brand.radiusSmall / 2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (automatic)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        notificationEventLabel(message.event),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: caption,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  SelectableText(
                    message.body,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: <Widget>[
                  Text(
                    formatTime(message.at),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (message.route != null)
                    Text(
                      '· ${message.route == 'sim' ? 'Via SIM' : 'Via gateway'}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  MessageStatus(message: message),
                ],
              ),
            ),
            // The reason, where a touch screen can read it. The console keeps
            // this in a tooltip.
            if (look.isProblem && look.detail != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
                child: Text(
                  look.detail!,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
