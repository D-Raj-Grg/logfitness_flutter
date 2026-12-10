// The round avatar and the Member / Visitor tag shared by the conversation
// list, the call log and the thread header.
//
// Two letters from the name, a hash for a number nobody owns, and a tint for a
// member -- the console's `AvatarFallback` and the pill beside it, so a row
// reads the same on both clients.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/domain/format/phone_numbers.dart';

class PhoneAvatar extends StatelessWidget {
  const PhoneAvatar({required this.name, required this.isMember, super.key});

  /// Null for a number nobody owns.
  final String? name;
  final bool isMember;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      backgroundColor: isMember
          ? scheme.primaryContainer
          : scheme.surfaceContainerHighest,
      foregroundColor: isMember
          ? scheme.onPrimaryContainer
          : scheme.onSurfaceVariant,
      child: ExcludeSemantics(child: Text(nameInitials(name))),
    );
  }
}

/// "Member" or "Visitor". Members are tinted, as in the console.
class PhoneKindTag extends StatelessWidget {
  const PhoneKindTag({required this.isMember, super.key});

  final bool isMember;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Brand.spaceSm - 2),
      decoration: BoxDecoration(
        color: isMember ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(Brand.radiusLarge),
        border: Border.all(
          color: isMember
              ? scheme.primary.withValues(alpha: 0.3)
              : scheme.outlineVariant,
        ),
      ),
      child: Text(
        isMember ? 'Member' : 'Visitor',
        style: theme.textTheme.labelSmall?.copyWith(
          color: isMember ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
