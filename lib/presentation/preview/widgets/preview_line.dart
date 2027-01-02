import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../core/text/bidi.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/entities/singer.dart';
import '../../../domain/sync/word_timing.dart';

enum LineState { past, playing, upcoming }

class PreviewLine extends StatelessWidget {
  const PreviewLine({
    super.key,
    required this.line,
    required this.singer,
    required this.showSinger,
    required this.alignEnd,
    required this.state,
    required this.onTap,
    required this.onLongPress,
    required this.position,
  });

  final LyricLine line;
  final Singer? singer;
  final bool showSinger;
  final bool alignEnd;
  final LineState state;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  /// The song's position in seconds, for the playing line's words to fill.
  final ProviderListenable<double> position;

  @override
  Widget build(BuildContext context) {
    final playing = state == LineState.playing;
    final opacity = switch (state) {
      LineState.playing => 1.0,
      LineState.upcoming => 0.4,
      LineState.past => 0.25,
    };
    final main = [
      for (var i = 0; i < line.words.length; i++)
        if (!line.words[i].background) i,
    ];
    final background = [
      for (var i = 0; i < line.words.length; i++)
        if (line.words[i].background) i,
    ];

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedOpacity(
        duration: AppMotion.standard,
        opacity: opacity,
        child: AnimatedScale(
          duration: AppMotion.standard,
          curve: AppMotion.easeOut,
          scale: playing ? 1 : 0.94,
          alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            spacing: 4,
            children: [
              if (showSinger && singer != null)
                Text(
                  singer!.name,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.colors.mutedForeground),
                ),
              if (main.isNotEmpty)
                _Words(
                  line: line,
                  indexes: main,
                  playing: playing,
                  background: false,
                  alignEnd: alignEnd,
                  position: position,
                ),
              if (background.isNotEmpty)
                _Words(
                  line: line,
                  indexes: background,
                  playing: playing,
                  background: true,
                  alignEnd: alignEnd,
                  position: position,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A run of words. The playing line fills word by word with the music; others are plain text.
class _Words extends ConsumerWidget {
  const _Words({
    required this.line,
    required this.indexes,
    required this.playing,
    required this.background,
    required this.alignEnd,
    required this.position,
  });

  final LyricLine line;
  final List<int> indexes;
  final bool playing;
  final bool background;
  final bool alignEnd;
  final ProviderListenable<double> position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = TextStyle(
      fontSize: background ? 20 : 28,
      height: 1.25,
      letterSpacing: -0.4,
      fontWeight: FontWeight.w700,
      fontStyle: background ? FontStyle.italic : FontStyle.normal,
      color: context.colors.foreground,
    );
    final timed = line.words.any((w) => w.time != null);
    if (!playing || !timed) {
      final words = [for (final i in indexes) line.words[i]];
      return Text(
        LyricLine.textOf(words),
        textDirection: directionOf(line.text),
        textAlign: alignEnd ? TextAlign.end : TextAlign.start,
        style: style,
      );
    }

    final position = ref.watch(this.position);
    final timings = resolveWordTimings(line);
    final groups = LyricLine.groupsOf(line.words)
        .map((g) => g.where(indexes.contains).toList())
        .where((g) => g.isNotEmpty);

    return Wrap(
      textDirection: directionOf(line.text),
      alignment: alignEnd ? WrapAlignment.end : WrapAlignment.start,
      spacing: 8,
      children: [
        for (final group in groups)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final i in group)
                ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) {
                    final t = timings[i];
                    final fill = ((position - t.start) / (t.end - t.start)).clamp(0.0, 1.0);
                    return LinearGradient(
                      colors: [
                        context.colors.foreground,
                        context.colors.foreground,
                        context.colors.mutedForeground.withValues(alpha: 0.45),
                        context.colors.mutedForeground.withValues(alpha: 0.45),
                      ],
                      stops: [0, fill, fill, 1],
                    ).createShader(bounds);
                  },
                  child: Text(line.words[i].text, style: style),
                ),
            ],
          ),
      ],
    );
  }
}
