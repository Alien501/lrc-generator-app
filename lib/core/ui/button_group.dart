import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Port of shadcn `<ButtonGroup>`: buttons joined into one rounded block with hairline dividers.
class ButtonGroup extends StatelessWidget {
  const ButtonGroup({super.key, required this.children});

  final List<Widget> children;

  static bool isInside(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_InGroup>() != null;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: _InGroup(
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) VerticalDivider(width: 1, color: context.colors.border),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InGroup extends InheritedWidget {
  const _InGroup({required super.child});

  @override
  bool updateShouldNotify(_InGroup oldWidget) => false;
}
