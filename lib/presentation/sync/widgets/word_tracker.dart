import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../domain/entities/lyric_line.dart';
import '../sync_controller.dart';

/// Port of the web `WordByWordControl`: a wide slider over the active line's characters,
/// with a dot where each word starts, and a button to redo the line.
class WordTracker extends ConsumerWidget {
  const WordTracker({super.key});

  static const _thumbRadius = 16.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(syncProvider.select((s) => s.current?.words));
    final tracker = ref.watch(syncProvider.select((s) => s.tracker));
    final sync = ref.read(syncProvider.notifier);

    final length = words == null ? 0 : WordSpan.lengthOf(words);
    // An empty line still needs some room to slide through.
    final max = length < 1 ? 1.0 : length.toDouble();
    final spans = words == null ? const <WordSpan>[] : WordSpan.of(words);

    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                left: _thumbRadius,
                right: _thumbRadius,
                child: LayoutBuilder(
                  builder: (context, box) => Stack(
                    children: [
                      for (final span in spans)
                        Positioned(
                          left: span.start / max * box.maxWidth - 2,
                          top: box.maxHeight / 2 - 2,
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: context.colors.foreground.withValues(alpha: 0.4),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 24,
                  padding: const EdgeInsets.symmetric(horizontal: _thumbRadius),
                  activeTrackColor: context.colors.foreground.withValues(alpha: 0.2),
                  inactiveTrackColor: context.colors.foreground.withValues(alpha: 0.1),
                  thumbShape: _GripThumb(
                    radius: _thumbRadius,
                    fill: context.colors.primary,
                    grip: context.colors.primaryForeground,
                  ),
                  overlayShape: SliderComponentShape.noOverlay,
                  trackShape: const RoundedRectSliderTrackShape(),
                ),
                child: Slider(
                  value: tracker.clamp(0, max),
                  max: max,
                  onChanged: words == null ? null : sync.track,
                  onChangeEnd: (_) => sync.finishTrack(),
                ),
              ),
            ],
          ),
        ),
        AppButton.icon(
          onPressed: sync.resetCurrentLine,
          icon: AppIcons.restartLine,
          variant: ButtonVariant.primary,
          tooltip: 'Redo this line',
        ),
      ],
    );
  }
}

/// A filled circle with three bars, like the web slider's thumb.
class _GripThumb extends SliderComponentShape {
  const _GripThumb({required this.radius, required this.fill, required this.grip});

  final double radius;
  final Color fill;
  final Color grip;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawShadow(Path()..addOval(Rect.fromCircle(center: center, radius: radius)), Colors.black, 4, false);
    canvas.drawCircle(center, radius, Paint()..color = fill);
    final bar = Paint()
      ..color = grip
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final dy in [-6.0, 0.0, 6.0]) {
      canvas.drawLine(center + Offset(-8, dy), center + Offset(8, dy), bar);
    }
  }
}
