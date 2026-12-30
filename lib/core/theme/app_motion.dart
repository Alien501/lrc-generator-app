import 'package:flutter/widgets.dart';

/// One set of curves and durations for the whole app.
///
/// [easeOut] for things arriving or leaving, [easeInOut] for things moving on screen, [sheet] for bottom sheets.
/// Anything used many times a minute (next line, hold, word to word) gets [quick] and no movement.
abstract final class AppMotion {
  static const easeOut = Cubic(0.23, 1, 0.32, 1);
  static const easeInOut = Cubic(0.77, 0, 0.175, 1);
  static const sheet = Cubic(0.32, 0.72, 0, 1);

  static const press = Duration(milliseconds: 120);
  static const quick = Duration(milliseconds: 150);
  static const toggle = Duration(milliseconds: 200);
  static const standard = Duration(milliseconds: 250);
  static const sheetIn = Duration(milliseconds: 400);
  static const sheetOut = Duration(milliseconds: 250);

  static const sheetStyle = AnimationStyle(
    curve: sheet,
    duration: sheetIn,
    reverseCurve: easeOut,
    reverseDuration: sheetOut,
  );

  /// Fades in rising a little, or only fades when the system asks for less motion.
  static Widget fadeRise(BuildContext context, Widget child, Animation<double> animation) {
    final fade = FadeTransition(opacity: animation, child: child);
    if (reduced(context)) return fade;
    return SlideTransition(
      position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(animation),
      child: fade,
    );
  }

  /// The system's "remove animations" setting: keep fades, drop movement.
  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
