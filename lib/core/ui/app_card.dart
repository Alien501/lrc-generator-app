import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A group of related things: a soft fill, no border, no shadow.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(color: context.colors.secondary, borderRadius: BorderRadius.circular(AppRadius.md)),
    child: child,
  );
}
