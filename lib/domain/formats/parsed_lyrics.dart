import '../entities/lyric_line.dart';
import '../entities/singer.dart';
import 'lrc_parser.dart';
import 'ttml_parser.dart';

class ParsedLyrics {
  const ParsedLyrics({required this.lines, required this.mode, required this.isSynced, this.singers = Singer.defaults});

  final List<LyricLine> lines;
  final SyncMode mode;
  final bool isSynced;
  final List<Singer> singers;

  /// The lyrics as plain text, one line per row, without the trailing blank line.
  String get text {
    final body = lines.isNotEmpty && lines.last.isBlank ? lines.sublist(0, lines.length - 1) : lines;
    return body.map((l) => l.text).join('\n');
  }
}

/// Reads TTML, LRC (with or without word timing) or plain text, whichever [content] is.
ParsedLyrics parseLyrics(String content) => looksLikeTtml(content) ? parseTtml(content) : parseLrc(content);

bool hasTimestamps(String content) => parseLyrics(content).isSynced;

/// Plain text: one line per row, followed by a blank line the last real line can be "left" into.
List<LyricLine> parsePlain(String text) => [
  ...text.split('\n').map((row) => LyricLine.untimed(row.trim())),
  LyricLine.untimed(''),
];
