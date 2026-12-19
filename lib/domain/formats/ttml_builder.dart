import 'package:xml/xml.dart';

import '../entities/lyric_line.dart';
import '../entities/singer.dart';
import 'time_format.dart';

/// Apple Music style TTML, the format Better Lyrics reads: one `<p>` per line with its singer,
/// one `<span>` per word or syllable, and background vocals inside a `ttm:role="x-bg"` span.
String buildTtml(
  List<LyricLine> lines,
  SyncMode mode, {
  required List<Singer> singers,
  double? duration,
  String language = 'en',
}) {
  double? startOf(LyricLine line) => mode == SyncMode.word ? line.firstWordTime ?? line.time : line.time;

  final timed = [
    for (final line in lines)
      if (startOf(line) != null) line,
  ]..sort((a, b) => startOf(a)!.compareTo(startOf(b)!));
  final sung = [
    for (final line in timed)
      if (!line.isBlank) line,
  ];
  final used = {for (final line in sung) line.singer};
  final end = duration ?? (sung.isEmpty ? 0.0 : _endOf(sung.last, null, mode, startOf));

  final builder = XmlBuilder()..processing('xml', 'version="1.0" encoding="UTF-8"');
  builder.element(
    'tt',
    nest: () {
      builder
        ..attribute('xmlns', 'http://www.w3.org/ns/ttml')
        ..attribute('xmlns:ttm', 'http://www.w3.org/ns/ttml#metadata')
        ..attribute('xmlns:itunes', 'http://music.apple.com/lyric-ttml-internal')
        ..attribute('itunes:timing', mode == SyncMode.word ? 'Word' : 'Line')
        ..attribute('xml:lang', language);
      builder.element(
        'head',
        nest: () {
          builder.element(
            'metadata',
            nest: () {
              for (final singer in singers.where((s) => used.contains(s.id))) {
                builder.element(
                  'ttm:agent',
                  nest: () {
                    builder
                      ..attribute('type', singer.isGroup ? 'group' : 'person')
                      ..attribute('xml:id', singer.id);
                    builder.element(
                      'ttm:name',
                      nest: () {
                        builder
                          ..attribute('type', 'full')
                          ..text(singer.name);
                      },
                    );
                  },
                );
              }
            },
          );
        },
      );
      builder.element(
        'body',
        nest: () {
          builder.attribute('dur', formatTtmlTime(end));
          builder.element(
            'div',
            nest: () {
              if (sung.isNotEmpty) {
                builder
                  ..attribute('begin', formatTtmlTime(startOf(sung.first)!))
                  ..attribute('end', formatTtmlTime(end));
              }
              for (var i = 0; i < timed.length; i++) {
                final line = timed[i];
                if (line.isBlank) continue;
                final next = i + 1 < timed.length ? timed[i + 1] : null;
                builder.element(
                  'p',
                  nest: () {
                    builder
                      ..attribute('begin', formatTtmlTime(startOf(line)!))
                      ..attribute('end', formatTtmlTime(_endOf(line, next, mode, startOf, fallback: end)));
                    if (line.singer != null) builder.attribute('ttm:agent', line.singer!);
                    if (mode == SyncMode.word) {
                      _words(builder, line.words);
                    } else {
                      builder.text(line.text);
                    }
                  },
                );
              }
            },
          );
        },
      );
    },
  );
  return builder.buildDocument().toXmlString();
}

double _endOf(LyricLine line, LyricLine? next, SyncMode mode, double? Function(LyricLine) startOf, {double? fallback}) {
  final start = startOf(line)!;
  final wordEnd = mode == SyncMode.word ? line.lastWordEnd : null;
  final candidate = wordEnd ?? (next == null ? null : startOf(next)) ?? fallback;
  return candidate == null || candidate <= start ? start + 4 : candidate;
}

/// Writes main words, then any background words grouped in one `x-bg` span.
void _words(XmlBuilder builder, List<Word> words) {
  final main = [
    for (final w in words)
      if (!w.background) w,
  ];
  final background = [
    for (final w in words)
      if (w.background) w,
  ];
  _spans(builder, main);
  if (background.isEmpty) return;
  if (main.isNotEmpty) builder.text(' ');
  builder.element(
    'span',
    nest: () {
      builder.attribute('ttm:role', 'x-bg');
      _spans(builder, background);
    },
  );
}

void _spans(XmlBuilder builder, List<Word> words) {
  for (var i = 0; i < words.length; i++) {
    final word = words[i];
    builder.element(
      'span',
      nest: () {
        if (word.time != null) builder.attribute('begin', formatTtmlTime(word.time!));
        if (word.end != null) builder.attribute('end', formatTtmlTime(word.end!));
        builder.text(word.text);
      },
    );
    if (i + 1 < words.length && !word.joinsNext) builder.text(' ');
  }
}
