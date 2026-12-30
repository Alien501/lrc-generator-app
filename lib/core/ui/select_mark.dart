import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../theme/app_colors.dart';
import 'app_icon.dart';

class SelectMark extends StatelessWidget {
  const SelectMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.quick,
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: selected ? context.colors.primary : null,
      border: selected ? null : Border.all(color: context.colors.activeBorder, width: 1.5),
    ),
    child: selected ? Center(child: AppIcon(AppIcons.check, size: 16, color: context.colors.primaryForeground)) : null,
  );
}
