import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../theme/app_colors.dart';
import 'app_icon.dart';

/// A short list of options in a bottom sheet; resolves to the one tapped, or null when dismissed.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> values,
  required T selected,
  required String Function(T) labelOf,
  String? Function(T)? detailOf,
}) => showModalBottomSheet<T>(
  context: context,
  sheetAnimationStyle: AppMotion.sheetStyle,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final value in values)
                InkWell(
                  onTap: () => Navigator.of(context).pop(value),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Text(
                                labelOf(value),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: value == selected ? FontWeight.w600 : FontWeight.w400,
                                ),
                              ),
                              if (detailOf?.call(value) case final detail?)
                                Text(detail, style: TextStyle(fontSize: 13, color: context.colors.mutedForeground)),
                            ],
                          ),
                        ),
                        if (value == selected) AppIcon(AppIcons.check, color: context.colors.primary),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    ),
  ),
);
