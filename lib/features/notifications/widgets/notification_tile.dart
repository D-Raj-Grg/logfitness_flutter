// One row of the delivery log.
//
// A phone row is not the console's table with columns removed. The question
// being answered here is "was this person told, and if not why not", so the
// recipient leads, the status sits where the eye lands after it, and the body
// -- which is the thing that was actually said -- gets two lines rather than
// one.
//
// Three lines, each with one job, so the eye can skim down the left edge:
//   1. who it was for, and when
//   2. what was said
//   3. why it was sent, over which channel, and how it ended up
// The failure text is not secondary and is not buried in the grey: it gets its
// own tinted block, but only for a row that actually failed. A skipped row's
// explanation stays quiet, because "no gateway on this channel" is not an error.
//
// A fourth line appears only when there is something to say about the road the
// message took -- the console's "Via" column and the ticks under its status.
// It names the gym's own SIM (and the reader it sat in) or the paid gateway,
// and, for a SIM message sent with a delivery report asked for, ticks it: one
// tick for "the SIM handed it over", two for "the network says it arrived".
// "Sent" and "delivered" are different claims, and the status badge on line 3
// only makes the first.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/notifications/notification_message.dart';
import 'package:logfitness_flutter/domain/enums/postgres_enums.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/features/notifications/notification_labels.dart';
import 'package:logfitness_flutter/features/notifications/widgets/notification_status_badge.dart';

class NotificationTile extends StatelessWidget {
  const NotificationTile({
    required this.message,
    this.senderName,
    this.deviceName,
    this.trailing,
    this.onTap,
    super.key,
  });

  final NotificationMessage message;

  /// The staff member who pressed Send, when this was sent by hand. Resolved by
  /// the caller -- the log has the id, not the name.
  final String? senderName;

  /// The reader a SIM-sent message went out from, resolved by the caller for
  /// the same reason: the row has `device_id`, not the name. Absent when the
  /// row did not go through a SIM, or the reader is not one this person can
  /// read -- in which case the line says "Via SIM" and nothing more, as the
  /// console does.
  final String? deviceName;

  /// The row's overflow menu, where the reader may act on it. Absent on the
  /// member profile's Messages tab, which is a history rather than a queue.
  final Widget? trailing;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool failed = message.status == NotificationStatus.failed;

    final String reason = notificationEventShort(message.event);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Brand.spaceMd,
          Brand.spaceSm + Brand.spaceXs,
          Brand.spaceSm,
          Brand.spaceSm + Brand.spaceXs,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _StatusMark(status: message.status),
            const SizedBox(width: Brand.spaceMd - Brand.spaceXs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          message.toAddress,
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: Brand.spaceSm),
                      Text(
                        _sentAt(message.createdAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Brand.spaceXs),
                  Text(
                    message.body,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (message.lastError != null) ...<Widget>[
                    const SizedBox(height: Brand.spaceSm),
                    _Reason(text: message.lastError!, isError: failed),
                  ],
                  const SizedBox(height: Brand.spaceSm),
                  Row(
                    children: <Widget>[
                      Icon(
                        _channelIcon(message.channel),
                        size: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: Brand.spaceXs),
                      Flexible(
                        child: Text(
                          <String>[
                            // The word as well as the icon: Viber's and
                            // SMS's glyphs are not distinguishable at 14px.
                            notificationChannelLabel(message.channel),
                            reason,
                            // Null `created_by` means a sweep raised it. Saying
                            // who pressed Send is half the point of the column.
                            if (senderName != null) 'by $senderName',
                            if (message.attempts > 1)
                              '${message.attempts} attempts',
                          ].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: Brand.spaceSm),
                      NotificationStatusBadge(message.status),
                    ],
                  ),
                  if (_ViaLine.hasContent(message)) ...<Widget>[
                    const SizedBox(height: Brand.spaceSm),
                    _ViaLine(message: message, deviceName: deviceName),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  static IconData _channelIcon(NotificationChannel channel) =>
      switch (channel) {
        NotificationChannel.sms => Icons.sms_outlined,
        NotificationChannel.viber => Icons.chat_bubble_outline,
        NotificationChannel.email => Icons.mail_outline,
      };

  /// "Today, 14:05", "Yesterday, 09:30", or "05 Oct, 14:05". The year only
  /// appears once the message is old enough for it to matter.
  static String _sentAt(Object createdAt) {
    final DateTime now = DateTime.now().toUtc();
    final String day = formatDate(createdAt);
    final String time = formatTime(createdAt);
    if (day == formatDate(now)) return 'Today, $time';
    if (day == formatDate(now.subtract(const Duration(days: 1)))) {
      return 'Yesterday, $time';
    }
    // "05 Oct 2026" -> "05 Oct" when it is this year.
    final List<String> parts = day.split(' ');
    final bool thisYear =
        parts.length == 3 && parts[2] == formatDate(now).split(' ').last;
    return '${thisYear ? '${parts[0]} ${parts[1]}' : day}, $time';
  }
}

/// Which road the message took, and whether the network says it arrived.
///
/// Dart twin of the console's `ViaCell` plus the delivery lines under its
/// status badge (`components/notifications/notifications-table.tsx`), with the
/// same words: "SIM", "N SIM tries", "Delivered", "Not delivered". "Via" is
/// added to the two labels that stand alone because on a phone there is no
/// column heading to say what a bare "SIM" is.
class _ViaLine extends StatelessWidget {
  const _ViaLine({required this.message, required this.deviceName});

  final NotificationMessage message;
  final String? deviceName;

  /// Whether there is anything to put on the line at all, so the caller does
  /// not reserve a gap for an empty one. A row nothing has claimed yet (no
  /// route, no provider) and a gateway-less skip have nothing to say.
  static bool hasContent(NotificationMessage message) =>
      message.isViaSim ||
      message.provider != null ||
      message.isDelivered ||
      message.isNotDelivered ||
      message.isAwaitingDelivery;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle? quiet = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    final List<Widget> via = <Widget>[];
    if (message.isViaSim) {
      final String detail = <String>[
        ?deviceName,
        if (message.simAttempts > 1) '${message.simAttempts} SIM tries',
      ].join(' · ');
      via.add(
        // Its own chip, as the console gives the SIM its own badge: the gym's
        // own SIM is the one route that costs nothing per message and can be
        // switched off in a drawer, so it is worth telling apart at a glance.
        Container(
          key: const ValueKey<String>('notification-via-sim'),
          padding: const EdgeInsets.symmetric(
            horizontal: Brand.spaceSm,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(Brand.radiusSmall),
          ),
          child: Text(
            'Via SIM',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onTertiaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
      if (detail.isNotEmpty) {
        via
          ..add(const SizedBox(width: Brand.spaceSm))
          ..add(
            Flexible(
              child: Text(
                detail,
                style: quiet,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
      }
    } else if (message.provider != null) {
      // One route per org and no fallback: a gateway row never came off the
      // SIM, so there is no second name to give it.
      via.add(
        Flexible(
          child: Text(
            'Via ${notificationGatewayLabel(message.provider!)}',
            style: quiet,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    return Row(
      children: <Widget>[
        ...via,
        const Spacer(),
        _DeliveryTicks(message: message),
      ],
    );
  }
}

/// ✓ the SIM handed it over and the report is not back, ✓✓ the network says it
/// arrived, ✗ the network says it did not.
///
/// Drawn only for a row with a report to show. A `sent` row with no
/// `delivery_status` -- every gateway row, and a SIM with reports off -- gets
/// nothing: its badge already says everything that is known, and a tick would
/// claim a report that was never asked for.
class _DeliveryTicks extends StatelessWidget {
  const _DeliveryTicks({required this.message});

  final NotificationMessage message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    if (message.isDelivered) {
      final DateTime? at = message.deliveredAt;
      return Tooltip(
        message: at == null ? 'Delivered' : 'Delivered ${formatDateTime(at)}',
        child: _tick(
          context,
          icon: Icons.done_all_rounded,
          label: 'Delivered',
          color: scheme.secondary,
        ),
      );
    }
    if (message.isNotDelivered) {
      return _tick(
        context,
        icon: Icons.close_rounded,
        label: 'Not delivered',
        color: scheme.error,
      );
    }
    if (message.isAwaitingDelivery) {
      // No visible word: the console shows nothing for a pending report, and
      // inventing a sentence for it here would be a claim of its own. The tick
      // is the claim -- sent, not yet confirmed -- and a screen reader gets it
      // in words.
      return Tooltip(
        message: 'Sent. Waiting for the network to confirm.',
        child: Semantics(
          label: 'Sent, waiting for the network to confirm',
          child: ExcludeSemantics(
            child: Icon(
              Icons.done_rounded,
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _tick(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 16, color: color),
        const SizedBox(width: Brand.spaceXs),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
        ),
      ],
    );
  }
}

/// The round marker at the start of a row: the outcome as a shape, so a long
/// log can be skimmed for the one that is red before any word is read.
class _StatusMark extends StatelessWidget {
  const _StatusMark({required this.status});

  final NotificationStatus status;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    final (
      IconData icon,
      Color background,
      Color foreground,
    ) = switch (status) {
      NotificationStatus.sent => (
        Icons.check_rounded,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      NotificationStatus.sending => (
        Icons.north_east_rounded,
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      NotificationStatus.queued => (
        Icons.schedule_rounded,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      NotificationStatus.failed => (
        Icons.priority_high_rounded,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      NotificationStatus.skipped => (
        Icons.remove_rounded,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      NotificationStatus.cancelled => (
        Icons.close_rounded,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };

    // Decorative: the badge on the same row carries the word, and a screen
    // reader should not hear the outcome twice.
    return ExcludeSemantics(
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: foreground),
      ),
    );
  }
}

/// The explanation under a row that did not go out, in a block of its own so it
/// is not read as part of the message. Red only for `failed`.
class _Reason extends StatelessWidget {
  const _Reason({required this.text, required this.isError});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Brand.spaceSm + Brand.spaceXs,
        vertical: Brand.spaceSm,
      ),
      decoration: BoxDecoration(
        color: isError
            ? scheme.errorContainer.withValues(alpha: 0.5)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(Brand.radiusSmall),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: isError ? scheme.onErrorContainer : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
