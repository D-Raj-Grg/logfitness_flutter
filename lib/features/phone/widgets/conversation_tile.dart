// One row of the conversation list: who, what was last said, when, and whether
// anything is waiting.
//
// Mirrors `components/phone/conversation-list.tsx`. An unread conversation is
// the one thing a list like this exists to surface, so it is carried three
// ways at once -- a heavier name, a coloured time, and a count -- and none of
// them is colour alone.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/phone/phone_models.dart';
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';
import 'package:logfitness_flutter/features/phone/widgets/phone_avatar.dart';

class ConversationTile extends StatelessWidget {
  const ConversationTile({
    required this.conversation,
    required this.now,
    required this.onTap,
    super.key,
  });

  final PhoneConversation conversation;

  /// "Today", "Yesterday" and the weekday are relative to this.
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final PhoneConversation c = conversation;
    final String? name = c.displayName;
    final String title = name ?? formatMsisdn(c.msisdn);
    final bool unread = c.unread > 0;
    final bool known = c.memberId != null || c.visitorId != null;
    final String time = phoneListTime(c.lastAt, now);
    final String preview =
        '${c.lastDir == PhoneDirection.outbound ? 'You: ' : ''}${c.lastBody}';

    return Semantics(
      button: true,
      label: <String>[
        title,
        if (unread) '${c.unread} unread',
        time,
        preview,
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Brand.spaceMd,
            vertical: Brand.spaceSm + 4,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              PhoneAvatar(name: name, isMember: c.memberId != null),
              const SizedBox(width: Brand.spaceMd),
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
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: unread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: Brand.spaceSm),
                        Text(
                          time,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: unread
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                            fontWeight: unread ? FontWeight.w600 : null,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: unread
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (unread) ...<Widget>[
                          const SizedBox(width: Brand.spaceSm),
                          _UnreadCount(count: c.unread),
                        ],
                      ],
                    ),
                    if (known) ...<Widget>[
                      const SizedBox(height: Brand.spaceXs),
                      PhoneKindTag(isMember: c.memberId != null),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnreadCount extends StatelessWidget {
  const _UnreadCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(Brand.radiusLarge),
      ),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onPrimary,
        ),
      ),
    );
  }
}
