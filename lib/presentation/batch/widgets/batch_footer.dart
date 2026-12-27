import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// The bar at the bottom of each batch step.
class BatchFooter extends StatelessWidget {
  const BatchFooter({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.colors.card,
      border: Border(top: BorderSide(color: context.colors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: children),
      ),
    ),
  );
}
