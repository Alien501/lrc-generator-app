import '../entities/lyric_line.dart';
import '../entities/singer.dart';
import 'parsed_lyrics.dart';

final _leadingTime = RegExp(r'^\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]');
final _wordTime = RegExp(r'<(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?>');
final _metadata = RegExp(r'^\[(ti|ar|al|by|re|ve|lr|length|offset):.*\]$', caseSensitive: false);

/// `v1: words…`, how some LRC files say who sings.
final _singer = RegExp(r'^\s*(v\d{1,4}):\s*', caseSensitive: false);

/// `[bg: <00:10.00>ooh…]`, background vocals on a row of their own.
final _background = RegExp(r'^\[bg:\s*(.*)\]$', caseSensitive: false);
final _offset = RegExp(r'^\[offset:\s*([+-]?\d+)\s*\]$', caseSensitive: false);
final _spaces = RegExp(r'\s+');

/// LRC with line timestamps and optional `<mm:ss.xx>` word timestamps (enhanced / A2).
/// Singer marks (`v1:`) and background rows (`[bg: …]`) are understood, not shown as words.
/// Text with no timestamps is read as plain lyrics, with LRC metadata rows dropped.
ParsedLyrics parseLrc(String content) {
  final rows = content.split(RegExp(r'\r?\n'));
  final entries = <({double time, List<Word>? words, String text, String? singer})>[];
  String? lastSinger;
  var offsetSeconds = 0.0;

  for (final raw in rows) {
    final row = raw.trim();
    if (row.isEmpty) continue;

    final offset = _offset.firstMatch(row);
    if (offset != null) {
      offsetSeconds = int.parse(offset.group(1)!) / 1000;
      continue;
    }

    final background = _timedWords(_background.firstMatch(row)?.group(1) ?? '');
    final backgroundTime = background?.map((w) => w.time).nonNulls.firstOrNull;
    if (background != null && backgroundTime != null) {
      final words = [for (final w in background) w.withBackground(true)];
      entries.add((time: backgroundTime, words: words, text: LyricLine.textOf(words), singer: lastSinger));
      continue;
    }

    final times = <double>[];
    var rest = row;
    RegExpMatch? match;
    while ((match = _leadingTime.firstMatch(rest)) != null) {
      times.add(_seconds(match!));
      rest = rest.substring(match.end);
    }
    if (times.isEmpty) continue;

    final mark = _singer.firstMatch(rest);
    if (mark != null) rest = rest.substring(mark.end);
    lastSinger = mark?.group(1)!.toLowerCase();

    final words = _timedWords(rest);
    final text = words == null ? rest.trim() : LyricLine.textOf(words);
    for (final time in times) {
      entries.add((time: time, words: words, text: text, singer: lastSinger));
    }
  }

  if (entries.isEmpty) {
    final plain = rows.map((r) => r.trim()).where((r) => r.isNotEmpty && !_metadata.hasMatch(r)).join('\n');
    return ParsedLyrics(lines: parsePlain(plain), mode: SyncMode.line, isSynced: false);
  }

  entries.sort((a, b) => a.time.compareTo(b.time));
  double? shift(double? t) => t == null ? null : (t + offsetSeconds).clamp(0, double.infinity).toDouble();

  final lines = [
    for (final e in entries)
      LyricLine(
        text: e.text,
        time: shift(e.time),
        singer: e.singer,
        words: e.words == null
            ? LyricLine.wordsOf(e.text)
            : [for (final w in e.words!) w.stamped(time: shift(w.time), end: shift(w.end))],
      ),
    const LyricLine(text: '', words: []),
  ];
  final hasWordTiming = entries.any((e) => e.words != null);

  return ParsedLyrics(
    lines: lines,
    mode: hasWordTiming ? SyncMode.word : SyncMode.line,
    isSynced: true,
    singers: Singer.forIds([for (final e in entries) e.singer]),
  );
}

/// Splits `<t1>Hel<t2>lo <t3>world<t4>` into timed words. A tag with no text after it closes
/// the word before it; text glued to the next tag (no space) joins the next word.
List<Word>? _timedWords(String text) {
  final tags = _wordTime.allMatches(text).toList();
  if (tags.isEmpty) return null;

  final words = <Word>[];
  var spaceBefore = true;

  void add(String chunk, double? time) {
    final parts = chunk.trim().split(_spaces).where((p) => p.isNotEmpty).toList();
    for (var i = 0; i < parts.length; i++) {
      final startsFresh = i > 0 || spaceBefore || chunk.startsWith(_spaces);
      if (words.isNotEmpty && !startsFresh) {
        words.last = words.last.joined();
      }
      words.add(Word(parts[i], time: i == 0 ? time : null));
    }
  }

  add(text.substring(0, tags.first.start), null);
  spaceBefore = text.substring(0, tags.first.start).endsWith(' ');

  for (var i = 0; i < tags.length; i++) {
    final stop = i + 1 < tags.length ? tags[i + 1].start : text.length;
    final chunk = text.substring(tags[i].end, stop);
    final time = _seconds(tags[i]);
    if (chunk.trim().isEmpty) {
      if (words.isNotEmpty && words.last.end == null) words.last = words.last.stamped(time: words.last.time, end: time);
      spaceBefore = spaceBefore || chunk.isNotEmpty;
      continue;
    }
    add(chunk, time);
    spaceBefore = chunk.endsWith(' ');
  }

  for (var i = 0; i < words.length - 1; i++) {
    if (words[i].time != null && words[i].end == null) {
      words[i] = words[i].stamped(time: words[i].time, end: words[i + 1].time);
    }
  }
  return words.isEmpty ? null : words;
}

double _seconds(RegExpMatch m) {
  final fraction = m.group(3);
  final ms = fraction == null ? 0 : int.parse(fraction.padRight(3, '0'));
  return int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!) + ms / 1000;
}
