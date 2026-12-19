import '../entities/lyrics_result.dart';

/// Best first: the exact title searched for, then the closest matches, the right length, the richest timing.
List<LyricsResult> ranked(Iterable<LyricsResult> results, double songDuration, {String query = ''}) {
  final wanted = _words(query).join(' ');
  int match(LyricsResult r) {
    final title = _coreTitle(r.title);
    if (title == wanted || '$title ${_words(r.artist).join(' ')}'.startsWith(wanted)) return 0;
    return 1 + ((1 - relevance(r, query)) * 4).round();
  }

  int score(LyricsResult r) =>
      match(r) * 100 +
      (r.matchesLength(songDuration) ? 0 : 10) +
      switch (r.timing) {
        ResultTiming.word => 0,
        ResultTiming.unknown => 1,
        ResultTiming.line => 2,
        ResultTiming.plain => 3,
      };
  return results.toList()..sort((a, b) => score(a).compareTo(score(b)));
}

/// Share of the search words found in the result's title and artist, from 0 to 1.
double relevance(LyricsResult result, String query) {
  final wanted = _words(query);
  if (wanted.isEmpty) return 1;
  final found = _words('${result.title} ${result.artist}').toSet();
  return wanted.where(found.contains).length / wanted.length;
}

/// The title without "(From …)", "(feat. …)" or "- Remastered" style additions, as plain words.
String _coreTitle(String title) => _words(title.replaceAll(RegExp(r'\(.*?\)|\[.*?\]|\s-\s.*$'), '')).join(' ');

List<String> _words(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.length > 1)
    .toList();

const _entities = {'&quot;': '"', '&amp;': '&', '&#39;': "'", '&apos;': "'", '&lt;': '<', '&gt;': '>'};

/// Some providers send titles with HTML entities still in them.
String decodeEntities(String? text) =>
    (text ?? '').replaceAllMapped(RegExp('&(quot|amp|#39|apos|lt|gt);'), (m) => _entities[m.group(0)]!);
