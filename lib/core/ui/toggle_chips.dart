import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../theme/app_colors.dart';

class ToggleChips<T> extends StatelessWidget {
  const ToggleChips({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: 12),
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final value = values[i];
          final active = value == selected;
          return GestureDetector(
            onTap: () => onSelected(value),
            child: AnimatedContainer(
              duration: AppMotion.toggle,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: active ? context.colors.primary : context.colors.secondary,
                shape: const StadiumBorder(),
              ),
              child: Text(
                labelOf(value),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? context.colors.primaryForeground : context.colors.foreground,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
