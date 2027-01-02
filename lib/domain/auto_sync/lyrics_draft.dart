import 'dart:math' as math;

import '../entities/lyric_line.dart';
import 'line_aligner.dart';

/// A singer breathes between lines: a pause this long starts a new one.
const _pause = 0.5;

/// Past this many words a line breaks at the next small pause, and past [_mostWords] at any word, so a long run of
/// singing still reads as lyrics.
const _manyWords = 7;
const _smallPause = 0.15;
const _mostWords = 12;

/// Lyrics written from what the speech model heard, one line per sung phrase, each timed from its first word.
List<LyricLine> draftLyrics(List<HeardWord> heard) {
  final words = [...heard.where((w) => w.text.trim().isNotEmpty)]..sort((a, b) => a.start.compareTo(b.start));
  final phrases = <List<HeardWord>>[];
  for (final word in words) {
    final phrase = phrases.lastOrNull;
    final gap = phrase == null ? double.infinity : word.start - phrase.last.end;
    final full = phrase != null && (phrase.length >= _mostWords || (phrase.length >= _manyWords && gap >= _smallPause));
    if (phrase == null || gap >= _pause || full) {
      phrases.add([word]);
    } else {
      phrase.add(word);
    }
  }
  return [
    for (final phrase in phrases)
      LyricLine.untimed(phrase.map((w) => w.text.trim()).join(' '))
          .withTime(math.max(0, phrase.first.start - speechLateness)),
  ];
}
