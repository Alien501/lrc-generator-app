import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../theme/app_colors.dart';

/// A few options in one pill, all as wide as the widest; a raised thumb slides to the chosen one.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.height = 36,
    this.expand = false,
    this.detailOf,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;
  final double height;

  /// Fill the width it is given instead of fitting the labels.
  final bool expand;

  /// A short coloured note after a label, like "found".
  final String? Function(T)? detailOf;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final index = values.indexOf(selected);

    final segments = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (final value in values)
          Expanded(
            child: Semantics(
              selected: value == selected,
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(value),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: expand ? 6 : 11),
                  child: Center(
                    child: AnimatedDefaultTextStyle(
                      duration: AppMotion.toggle,
                      style: TextStyle(
                        fontFamily: AppFonts.sans,
                        fontSize: expand ? 14 : 13,
                        fontWeight: value == selected ? FontWeight.w600 : FontWeight.w500,
                        color: value == selected ? colors.primaryForeground : colors.mutedForeground,
                      ),
                      child: Text.rich(
                        TextSpan(
                          text: labelOf(value),
                          children: [
                            if (detailOf?.call(value) case final detail?)
                              TextSpan(
                                text: '  · $detail',
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: value == selected
                                      ? colors.primaryForeground.withValues(alpha: 0.7)
                                      : colors.success,
                                ),
                              ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Container(
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: ShapeDecoration(color: colors.secondary, shape: const StadiumBorder()),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: AppMotion.standard,
              curve: AppMotion.easeInOut,
              alignment: Alignment(values.length < 2 ? 0 : -1 + 2 * index / (values.length - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / values.length,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: ShapeDecoration(color: colors.primary, shape: const StadiumBorder()),
                ),
              ),
            ),
          ),
          expand ? segments : IntrinsicWidth(child: segments),
        ],
      ),
    );
  }
}
