import 'package:xml/xml.dart';

import '../entities/lyric_line.dart';
import '../entities/singer.dart';
import 'parsed_lyrics.dart';
import 'time_format.dart';

bool looksLikeTtml(String content) {
  final head = content.trimLeft();
  return head.startsWith('<') && head.contains('<tt');
}

/// Apple Music / Better Lyrics style TTML: `<p>` lines, `<span>` words or syllables,
/// `ttm:agent` singers and `ttm:role="x-bg"` background vocals. Translations are skipped.
ParsedLyrics parseTtml(String content) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(content);
  } on XmlException {
    return ParsedLyrics(lines: parsePlain(''), mode: SyncMode.line, isSynced: false);
  }

  final singers = _singers(doc);
  final lines = <LyricLine>[];
  var wordTimed = false;

  for (final p in doc.findAllElements('p')) {
    final words = (_WordCollector()..read(p, background: false)).words;
    final begin = parseTtmlTime(p.getAttribute('begin'));
    final singer = p.getAttribute('ttm:agent') ?? p.getAttribute('agent');

    if (words.isNotEmpty) {
      wordTimed = wordTimed || words.any((w) => w.time != null);
      lines.add(LyricLine.fromWords(words, time: begin ?? words.first.time, singer: singer));
    } else {
      final text = p.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();
      lines.add(LyricLine(text: text, time: begin, words: LyricLine.wordsOf(text), singer: singer));
    }
  }

  final isSynced = lines.any((l) => l.time != null || l.firstWordTime != null);
  lines.add(const LyricLine(text: '', words: []));
  return ParsedLyrics(
    lines: lines,
    mode: wordTimed ? SyncMode.word : SyncMode.line,
    isSynced: isSynced,
    singers: _withDefaults(singers, lines),
  );
}

/// Walks a line's spans in order. Spans with no whitespace between them are syllables of one word.
class _WordCollector {
  final words = <Word>[];
  bool _gap = true;

  void read(XmlElement parent, {required bool background}) {
    for (final node in parent.children) {
      if (node is XmlText) {
        if (node.value.trim().isEmpty && node.value.isNotEmpty) _gap = true;
        continue;
      }
      if (node is! XmlElement || node.localName != 'span') continue;

      final role = node.getAttribute('ttm:role') ?? node.getAttribute('role');
      if (role == 'x-translation' || role == 'x-roman') continue;
      if (role == 'x-bg') {
        _gap = true;
        read(node, background: true);
        _gap = true;
        continue;
      }

      final text = node.innerText.trim();
      if (text.isEmpty) continue;
      if (words.isNotEmpty && !_gap) words.last = words.last.joined();
      words.add(
        Word(
          text,
          time: parseTtmlTime(node.getAttribute('begin')),
          end: parseTtmlTime(node.getAttribute('end')),
          background: background,
        ),
      );
      _gap = false;
    }
  }
}

List<Singer> _singers(XmlDocument doc) => [
  for (final agent in doc.findAllElements('ttm:agent'))
    if (agent.getAttribute('xml:id') case final String id)
      Singer(
        id,
        agent.findElements('ttm:name').firstOrNull?.innerText.trim() ?? _fallbackName(id),
        isGroup: agent.getAttribute('type') == 'group',
      ),
];

/// Imported singers first, then the defaults the file did not define, so tagging still works.
List<Singer> _withDefaults(List<Singer> found, List<LyricLine> lines) {
  final ids = {for (final s in found) s.id};
  final used = {for (final l in lines) l.singer}.whereType<String>();
  return [
    ...found,
    for (final id in used)
      if (!ids.contains(id)) Singer(id, _fallbackName(id), isGroup: id == 'v1000'),
    for (final s in Singer.defaults)
      if (!ids.contains(s.id) && !used.contains(s.id)) s,
  ];
}

String _fallbackName(String id) => id == 'v1000' ? 'Together' : 'Singer ${id.replaceFirst('v', '')}';
