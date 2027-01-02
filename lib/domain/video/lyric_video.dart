import 'dart:math' as math;

import '../entities/lyric_line.dart';

enum VideoShape { vertical, landscape }

/// [list] is like sing along, every line with the sung one lit; [single] shows one big line at a time.
enum VideoStyle { list, single }

/// Reels, Shorts and Status take these; a whole song is for YouTube.
enum VideoLength {
  s15(15),
  s30(30),
  s60(60),
  whole(null);

  const VideoLength(this.seconds);

  final int? seconds;
}

/// Starts this long before the first line, so the video doesn't open mid-word.
const _leadIn = 0.6;

/// The lines a video can show: sung, and with a time. The same rule as the website's `videoLines`.
List<LyricLine> videoLines(List<LyricLine> lines) => [
  for (final line in lines)
    if (!line.isBlank && (line.time ?? line.firstWordTime) != null) line,
];

/// When the video starts and ends in the song: from just before [from] for [length], or the whole song.
({double start, double end}) videoPart(List<LyricLine> lines, int from, VideoLength length, double duration) {
  final seconds = length.seconds;
  if (seconds == null || from >= lines.length) return (start: 0, end: duration);
  final first = lines[from];
  final start = math.max(0.0, (first.time ?? first.firstWordTime!) - _leadIn);
  return (start: start, end: duration > 0 ? math.min(duration, start + seconds) : start + seconds);
}
