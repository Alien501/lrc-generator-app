import 'package:flutter/material.dart';

import 'app_colors.dart';

ThemeData buildAppTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: c.primary,
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.primaryForeground,
    secondary: c.secondary,
    onSecondary: c.primary,
    surface: c.card,
    onSurface: c.foreground,
    error: c.destructive,
    outline: c.border,
  );

  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.sm),
    borderSide: BorderSide(color: c.border),
  );

  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    extensions: [c],
    fontFamily: AppFonts.sans,
    scaffoldBackgroundColor: c.page,
    splashFactory: NoSplash.splashFactory,
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: c.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      hintStyle: TextStyle(color: c.mutedForeground, fontSize: 14),
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(borderSide: BorderSide(color: c.activeBorder)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.card,
      contentTextStyle: TextStyle(color: c.foreground, fontFamily: AppFonts.sans, fontSize: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: c.border),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.md))),
    ),
    popupMenuTheme: PopupMenuThemeData(color: c.card),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary),
  );
}
