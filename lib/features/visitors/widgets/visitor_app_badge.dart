// The "App" mark on a visit booked in the members' app.
//
// An outlined pill so it reads as a fact about where the row came from and
// stays out of the way of the status pill, which is the thing that changes.
// The console's wording and tooltip (`visitors-table.tsx`): "App", "Booked in
// the members' app". Colour from the theme, nothing hardcoded.
import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';

class VisitorAppBadge extends StatelessWidget {
  const VisitorAppBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Tooltip(
      message: "Booked in the members' app",
      child: Semantics(
        label: "Booked in the members' app",
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Brand.spaceSm,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Brand.radiusSmall),
            border: Border.all(color: scheme.outline),
          ),
          child: Text(
            'App',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
