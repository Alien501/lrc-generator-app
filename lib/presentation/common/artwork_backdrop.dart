import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Puts [child] over the cover, blurred and darkened, the way music players show lyrics; light text reads best there.
/// Without a cover, [child] is shown on the page as it is.
class ArtworkBackdrop extends StatelessWidget {
  const ArtworkBackdrop({super.key, required this.artwork, required this.child});

  final Uint8List? artwork;

  /// Drawn with a transparent background when there is a cover.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final artwork = this.artwork;
    if (artwork == null) return child;
    return Theme(
      data: buildAppTheme(Brightness.dark),
      child: Builder(
        builder: (context) => Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: context.colors.page),
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60, tileMode: TileMode.decal),
              child: Image.memory(artwork, fit: BoxFit.cover, cacheWidth: 200, gaplessPlayback: true),
            ),
            ColoredBox(color: Colors.black.withValues(alpha: 0.45)),
            child,
          ],
        ),
      ),
    );
  }
}
