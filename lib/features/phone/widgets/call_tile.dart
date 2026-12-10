// One row of the call log: who rang, when, how long it rang, and what can be
// done about it.
//
// Mirrors `components/phone/calls-list.tsx`. The SIM cannot answer, so a call
// is a ring: the two actions are to ring back and to text.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/domain/format/dates.dart';
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';
import 'package:logfitness_flutter/features/phone/widgets/phone_avatar.dart';

class CallTile extends StatelessWidget {
  const CallTile({
    required this.call,
    required this.isNew,
    required this.onCallBack,
    required this.onMessage,
    super.key,
  });

  final SimCall call;

  /// Unseen when the tab opened, or still unseen -- see `PhoneCallsState.isNew`.
  final bool isNew;

  /// Null when the number cannot be dialled (a hidden number).
  final VoidCallback? onCallBack;

  /// Null when the number is not a mobile the gym can text.
  final VoidCallback? onMessage;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String? name = call.displayName;
    final String? number = call.fromMsisdn;
    final String? duration = callDuration(call.startedAt, call.endedAt);
    final String who =
        name ?? (number == null ? 'Hidden number' : formatMsisdn(number));

    final TextStyle? detail = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Container(
      color: isNew ? scheme.primaryContainer.withValues(alpha: 0.3) : null,
      padding: const EdgeInsets.symmetric(
        horizontal: Brand.spaceMd,
        vertical: Brand.spaceSm + 4,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PhoneAvatar(name: name, isMember: call.memberId != null),
          const SizedBox(width: Brand.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: Brand.spaceSm,
                  runSpacing: Brand.spaceXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Icon(
                      call.forwardTo != null
                          ? Icons.phone_forwarded_outlined
                          : Icons.phone_missed_outlined,
                      size: 16,
                      color: call.forwardTo == null && isNew
                          ? scheme.error
                          : scheme.onSurfaceVariant,
                      semanticLabel: call.forwardTo != null
                          ? 'Forwarded call'
                          : 'Missed call',
                    ),
                    Text(
                      who,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: isNew ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    if (call.memberId != null)
                      const PhoneKindTag(isMember: true)
                    else if (call.visitorId != null)
                      const PhoneKindTag(isMember: false),
                    if (isNew) _NewPill(),
                  ],
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: Brand.spaceSm,
                  children: <Widget>[
                    if (name != null && number != null)
                      Text(formatMsisdn(number), style: detail),
                    Text(formatDateTime(call.startedAt), style: detail),
                    Text(
                      '${call.rings} ${call.rings == 1 ? 'ring' : 'rings'}'
                      '${duration == null ? '' : ', $duration'}',
                      style: detail,
                    ),
                    if (call.forwardTo != null)
                      Text(
                        'Forwarded to ${formatMsisdn(call.forwardTo)}',
                        style: detail,
                      ),
                  ],
                ),
                if (onCallBack != null || onMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Brand.spaceSm),
                    child: Wrap(
                      spacing: Brand.spaceSm,
                      children: <Widget>[
                        if (onCallBack != null)
                          OutlinedButton.icon(
                            onPressed: onCallBack,
                            icon: const Icon(Icons.phone_outlined, size: 18),
                            label: const Text('Call back'),
                          ),
                        if (onMessage != null)
                          TextButton.icon(
                            onPressed: onMessage,
                            icon: const Icon(Icons.sms_outlined, size: 18),
                            label: const Text('Message'),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NewPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Brand.spaceSm - 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(Brand.radiusLarge),
      ),
      child: Text(
        'New',
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onPrimary,
        ),
      ),
    );
  }
}
