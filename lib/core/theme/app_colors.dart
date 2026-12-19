import 'package:flutter/material.dart';

/// The web app's shadcn "neutral" palette (light and `.dark`) plus the zinc shades it uses directly.
/// Read it with `context.colors`.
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
    required this.subtle,
    required this.destructive,
    required this.success,
    required this.warning,
  });

  static const light = AppPalette(
    page: Color(0xFFF4F4F5),
    card: Color(0xFFFFFFFF),
    foreground: Color(0xFF0A0A0A),
    primary: Color(0xFF171717),
    primaryForeground: Color(0xFFFAFAFA),
    secondary: Color(0xFFF5F5F5),
    mutedForeground: Color(0xFF737373),
    border: Color(0xFFE4E4E7),
    activeBorder: Color(0xFF9F9FA9),
    faded: Color(0xFF71717B),
    subtle: Color(0xFFFAFAFA),
    destructive: Color(0xFFE7000B),
    success: Color(0xFF008236),
    warning: Color(0xFFB45309),
  );

  static const dark = AppPalette(
    page: Color(0xFF0A0A0A),
    card: Color(0xFF171717),
    foreground: Color(0xFFFAFAFA),
    primary: Color(0xFFE5E5E5),
    primaryForeground: Color(0xFF171717),
    secondary: Color(0xFF262626),
    mutedForeground: Color(0xFFA1A1A1),
    border: Color(0xFF2E2E2E),
    activeBorder: Color(0xFF71717B),
    faded: Color(0xFF9F9FA9),
    subtle: Color(0xFF1F1F1F),
    destructive: Color(0xFFFF6467),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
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
  final Color subtle;
  final Color destructive;
  final Color success;
  final Color warning;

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
  static const sm = 6.0;
  static const md = 8.0;
}
