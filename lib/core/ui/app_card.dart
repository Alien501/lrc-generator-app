import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Port of shadcn `<Card>`: card surface, hairline border, small radius, soft shadow.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.borderColor,
    this.elevated = false,
    this.radius = AppRadius.sm,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? borderColor;
  final bool elevated;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? context.colors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: elevated ? 0.12 : 0.04),
            blurRadius: elevated ? 24 : 2,
            offset: Offset(0, elevated ? 8 : 1),
          ),
        ],
      ),
      child: child,
    );
  }
}
