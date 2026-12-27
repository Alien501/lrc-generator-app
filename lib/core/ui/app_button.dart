import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_icon.dart';
import 'button_group.dart';

enum ButtonVariant { primary, secondary, outline, ghost, destructive }

/// Port of the web app's shadcn `<Button>`.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.onPressed,
    this.label,
    this.icon,
    this.variant = ButtonVariant.primary,
    this.height = 36,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
    this.tooltip,
  });

  const AppButton.icon({
    super.key,
    required this.onPressed,
    required AppIcons this.icon,
    this.variant = ButtonVariant.secondary,
    this.height = 36,
    this.tooltip,
  }) : label = null,
       padding = const EdgeInsets.symmetric(horizontal: 10);

  final VoidCallback? onPressed;
  final String? label;
  final AppIcons? icon;
  final ButtonVariant variant;
  final double height;
  final EdgeInsets padding;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, border) = switch (variant) {
      ButtonVariant.primary => (context.colors.primary, context.colors.primaryForeground, null),
      ButtonVariant.secondary => (context.colors.secondary, context.colors.primary, null),
      ButtonVariant.outline => (context.colors.card, context.colors.primary, context.colors.border),
      ButtonVariant.ghost => (Colors.transparent, context.colors.primary, null),
      ButtonVariant.destructive => (
        context.colors.destructive.withValues(alpha: 0.1),
        context.colors.destructive,
        null,
      ),
    };
    final radius = ButtonGroup.isInside(context) ? 0.0 : AppRadius.sm;
    final enabled = onPressed != null;

    final button = Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: border == null ? BorderSide.none : BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            height: height,
            padding: padding,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (icon != null) AppIcon(icon!, color: foreground, size: height >= 48 ? 24 : 20),
                if (label != null)
                  Flexible(
                    child: Text(
                      label!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: foreground, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
