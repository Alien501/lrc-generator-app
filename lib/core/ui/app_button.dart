import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../theme/app_colors.dart';
import 'app_icon.dart';

enum ButtonVariant { primary, secondary, raised, outline, ghost, destructive }

/// The one button. Icon-only buttons are ghosts by default, so a toolbar is a row of glyphs, not of boxes.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.onPressed,
    this.label,
    this.icon,
    this.variant = ButtonVariant.primary,
    this.height = 40,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    this.tooltip,
    this.colors,
  });

  const AppButton.icon({
    super.key,
    required this.onPressed,
    required AppIcons this.icon,
    this.variant = ButtonVariant.ghost,
    this.height = 44,
    this.tooltip,
    this.colors,
  }) : label = null,
       padding = EdgeInsets.zero;

  final VoidCallback? onPressed;
  final String? label;
  final AppIcons? icon;
  final ButtonVariant variant;
  final double height;
  final EdgeInsets padding;
  final String? tooltip;

  /// Background and foreground for a brand button; the variant decides them otherwise.
  final (Color, Color)? colors;

  @override
  State<AppButton> createState() => _AppButtonState();
}

/// Sinks a little while pressed, and fades when it cannot be used.
class _AppButtonState extends State<AppButton> {
  bool _down = false;

  void _press(bool down) {
    if (widget.onPressed != null && down != _down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final AppButton(:label, :icon, :height, :padding, :tooltip, :onPressed) = widget;
    final (background, foreground, border) = switch (widget.variant) {
      _ when widget.colors != null => (widget.colors!.$1, widget.colors!.$2, null),
      ButtonVariant.primary => (context.colors.primary, context.colors.primaryForeground, null),
      ButtonVariant.secondary => (context.colors.secondary, context.colors.primary, null),
      ButtonVariant.raised => (context.colors.raised, context.colors.foreground, null),
      ButtonVariant.outline => (Colors.transparent, context.colors.primary, context.colors.border),
      ButtonVariant.ghost => (Colors.transparent, context.colors.primary, null),
      ButtonVariant.destructive => (
        context.colors.destructive.withValues(alpha: 0.1),
        context.colors.destructive,
        null,
      ),
    };
    final side = border == null ? BorderSide.none : BorderSide(color: border);
    // Big buttons and icon buttons are round; small labelled ones keep soft corners.
    final ShapeBorder shape = label == null
        ? CircleBorder(side: side)
        : height >= 44
        ? StadiumBorder(side: side)
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm), side: side);
    final enabled = onPressed != null;

    final button = AnimatedScale(
      scale: _down && !AppMotion.reduced(context) ? 0.97 : 1,
      duration: AppMotion.press,
      curve: AppMotion.easeOut,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.45,
        duration: AppMotion.toggle,
        child: Material(
          color: background,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            onTapDown: (_) => _press(true),
            onTapUp: (_) => _press(false),
            onTapCancel: () => _press(false),
            child: Container(
              height: height,
              width: label == null ? height : null,
              padding: label == null ? null : padding,
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (icon != null) AppIcon(icon, color: foreground, size: height >= 52 ? 24 : 22),
                  if (label != null)
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foreground,
                          fontSize: height >= 48 ? 15 : 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}
