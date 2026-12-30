import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/bidi.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../player/player_controller.dart';

/// Each word fills left to right as the tracker passes over it; a word that has been left stays filled.
/// Tapping a word goes to its time and opens it for editing.
class TrackedLine extends ConsumerWidget {
  const TrackedLine({
    super.key,
    required this.line,
    required this.tracker,
    required this.selected,
    required this.onSelect,
  });

  final LyricLine line;
  final double tracker;

  /// Index of the word being edited.
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spans = WordSpan.of(line.words);

    Widget piece(int i) => GestureDetector(
      onTap: () {
        final time = line.words[i].time;
        if (time != null) ref.read(playerProvider.notifier).seek(time);
        onSelect(i);
      },
      child: AnimatedContainer(
        duration: AppMotion.quick,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: i == selected ? context.colors.raised : null,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          boxShadow: i == selected
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 6, offset: const Offset(0, 1))]
              : null,
        ),
        child: _FilledWord(
          text: line.words[i].text,
          fill: _fill(line.words[i], spans[i]),
          background: line.words[i].background,
        ),
      ),
    );

    return Wrap(
      textDirection: directionOf(line.text),
      alignment: WrapAlignment.center,
      spacing: 0,
      runSpacing: 4,
      children: [
        for (final group in LyricLine.groupsOf(line.words))
          Row(mainAxisSize: MainAxisSize.min, children: [for (final i in group) piece(i)]),
      ],
    );
  }

  double _fill(Word word, WordSpan span) {
    if (word.end != null) return 1;
    if (word.time == null) return 0;
    final width = (span.end - span.start).clamp(1, double.infinity);
    return ((tracker - span.start) / width).clamp(0.0, 1.0);
  }
}

class _FilledWord extends StatelessWidget {
  const _FilledWord({required this.text, required this.fill, required this.background});

  final String text;
  final double fill;
  final bool background;

  @override
  Widget build(BuildContext context) {
    final showCaret = fill > 0 && fill < 1;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            colors: [
              context.colors.foreground,
              context.colors.foreground,
              context.colors.mutedForeground,
              context.colors.mutedForeground,
            ],
            stops: [0, fill, fill, 1],
          ).createShader(bounds),
          child: Text(
            text,
            style: TextStyle(
              fontSize: background ? 20 : 28,
              fontWeight: FontWeight.w700,
              fontStyle: background ? FontStyle.italic : FontStyle.normal,
              height: 1.5,
            ),
          ),
        ),
        if (showCaret)
          Positioned.fill(
            child: Align(
              alignment: Alignment(fill * 2 - 1, 0),
              child: Container(
                width: 3,
                height: 26,
                decoration: BoxDecoration(
                  color: context.colors.primary,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
