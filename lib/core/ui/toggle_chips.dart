import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A scrolling row of toggle chips, styled like shadcn `<Toggle>`. One is selected at a time.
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
      height: 32,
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
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? context.colors.primary : context.colors.card,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: active ? context.colors.primary : context.colors.border),
              ),
              child: Text(
                labelOf(value),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: active ? context.colors.primaryForeground : context.colors.primary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
