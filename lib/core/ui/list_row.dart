import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_icon.dart';

/// A plain row in a grouped list: a title, maybe a line under it, and what it is set to.
class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.title, this.subtitle, this.value, this.trailing, this.leading, this.onTap});

  final String title;
  final String? subtitle;

  /// The current setting, shown at the end with a chevron when the row opens a choice.
  final String? value;
  final Widget? trailing;
  final AppIcons? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            spacing: 12,
            children: [
              if (leading case final icon?) AppIcon(icon, color: context.colors.foreground, size: 22),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    if (subtitle case final subtitle?)
                      Text(subtitle, style: TextStyle(fontSize: 13, height: 1.35, color: muted)),
                  ],
                ),
              ),
              // The title keeps its room; a long value yields, as large text sizes need.
              if (value case final value?)
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 14, color: muted),
                  ),
                ),
              ?trailing,
              if (onTap != null && trailing == null) AppIcon(AppIcons.chevronRight, color: muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
