import '../entities/lrc_meta.dart';
import '../entities/lyric_line.dart';
import 'time_format.dart';

String buildLrc(List<LyricLine> lines, SyncMode mode, LrcMeta meta) {
  final header = [
    '[ti:${_or(meta.title, 'Title')}]',
    '[ar:${_or(meta.artist, 'Artist')}]',
    '[al:${_or(meta.album, 'Album')}]',
    '[lr:${_or(meta.lyricist, 'Unknown')}]',
    '[length:${_or(meta.length, '00:00')}]',
    '[by:${_or(meta.by, 'Generated with LRC Generator')}]',
    '[re:LRC Generator - ${mode == SyncMode.word ? 'Word-by-Word' : 'Line-by-Line'} Sync]',
    '',
  ];
  final body = mode == SyncMode.word ? _wordByWord(lines) : _lineByLine(lines);
  return [...header, ...body].join('\n');
}

Iterable<String> _lineByLine(List<LyricLine> lines) =>
    lines.where((line) => line.time != null).map((line) => '[${formatLrcTime(line.time!)}]${line.text}');

/// Each timed word is written as `<start>word<end>`. The end is left out when the next word starts
/// right then, and syllables of one word are written with no space between them.
Iterable<String> _wordByWord(List<LyricLine> lines) => lines.where((line) => !line.isBlank).map((line) {
  final out = StringBuffer('[${formatLrcTime(line.firstWordTime ?? line.time ?? 0)}]');
  for (var i = 0; i < line.words.length; i++) {
    final word = line.words[i];
    final next = i + 1 < line.words.length ? line.words[i + 1] : null;
    if (word.time != null) out.write('<${formatLrcTime(word.time!)}>');
    out.write(word.text);
    if (word.end != null && next?.time != word.end) out.write('<${formatLrcTime(word.end!)}>');
    if (next != null && !word.joinsNext) out.write(' ');
  }
  return out.toString();
});

String _or(String value, String fallback) => value.trim().isEmpty ? fallback : value.trim();
