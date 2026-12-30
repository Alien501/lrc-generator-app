import 'package:flutter/material.dart';

/// A quiet neutral palette: one page colour, [secondary] as the fill for anything grouped,
/// [card] for what floats above the page (sheets, menus). Read it with `context.colors`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.page,
    required this.card,
    required this.foreground,
    required this.primary,
    required this.primaryForeground,
    required this.secondary,
    required this.mutedForeground,
    required this.border,
    required this.activeBorder,
    required this.faded,
    required this.destructive,
    required this.success,
    required this.warning,
    required this.raised,
  });

  static const light = AppPalette(
    page: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    foreground: Color(0xFF0A0A0A),
    primary: Color(0xFF111111),
    primaryForeground: Color(0xFFFAFAFA),
    secondary: Color(0xFFECECF0),
    mutedForeground: Color(0xFF66666E),
    border: Color(0xFFE4E4E8),
    activeBorder: Color(0xFFA1A1AA),
    faded: Color(0xFFB4B4BB),
    destructive: Color(0xFFDC2626),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    raised: Color(0xFFFFFFFF),
  );

  static const dark = AppPalette(
    page: Color(0xFF0B0B0C),
    card: Color(0xFF161618),
    foreground: Color(0xFFF5F5F5),
    primary: Color(0xFFF2F2F2),
    primaryForeground: Color(0xFF111111),
    secondary: Color(0xFF262629),
    mutedForeground: Color(0xFFA1A1AA),
    border: Color(0xFF323237),
    activeBorder: Color(0xFF71717A),
    faded: Color(0xFF5C5C63),
    destructive: Color(0xFFF87171),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    raised: Color(0xFF36363B),
  );

  final Color page;
  final Color card;
  final Color foreground;
  final Color primary;
  final Color primaryForeground;
  final Color secondary;
  final Color mutedForeground;
  final Color border;
  final Color activeBorder;
  final Color faded;
  final Color destructive;
  final Color success;
  final Color warning;

  /// For something that sits on a [secondary] fill and must stand out from it: a button, a field.
  final Color raised;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) => t < 0.5 || other == null ? this : other;
}

extension AppPaletteContext on BuildContext {
  AppPalette get colors => Theme.of(this).extension<AppPalette>()!;
}

/// Geist for everything, Geist Mono where digits must line up (timestamps, durations).
abstract final class AppFonts {
  static const sans = 'Geist';
  static const mono = 'GeistMono';
}

abstract final class AppRadius {
  static const xs = 6.0;
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const pill = 999.0;
}

/// Colours that belong to someone else's brand and look the same in both themes.
abstract final class BrandColors {
  static const coffee = Color(0xFFFFDD00);
}
