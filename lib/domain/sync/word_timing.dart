import '../entities/lyric_line.dart';

typedef WordTiming = ({double start, double end});

const _defaultWordDuration = 0.3;
const _minWordDuration = 0.05;

/// Fills the gaps in a line's word stamps so every word can be animated during playback:
/// a word without a start begins where the previous one ended; without an end, it runs to the next stamp.
List<WordTiming> resolveWordTimings(LyricLine line) {
  final lineStart = line.time ?? line.firstWordTime ?? 0;
  final timings = <WordTiming>[];

  for (var i = 0; i < line.words.length; i++) {
    final word = line.words[i];
    final start = word.time ?? (i > 0 ? timings[i - 1].end : lineStart);
    final nextStamp = line.words.skip(i + 1).map((w) => w.time).whereType<double>().firstOrNull;
    final end = word.end ?? nextStamp ?? start + _defaultWordDuration;
    timings.add((start: start, end: end < start + _minWordDuration ? start + _minWordDuration : end));
  }

  return timings;
}
