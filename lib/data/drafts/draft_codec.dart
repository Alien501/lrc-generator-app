import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/lyrics_credit.dart';
import '../../domain/entities/singer.dart';
import '../../domain/sync/sync_session.dart';

/// Turns a [SyncSession] into JSON and back. Short keys keep long lyrics small on disk.
/// Word flags: `j` joins the next word, `b` background vocal.
abstract final class DraftCodec {
  static Map<String, Object?> encode(String identity, SyncSession session) => {
    'identity': identity,
    'mode': session.mode.name,
    'loadedSynced': session.loadedSynced,
    'activeLine': session.activeLine,
    'tracker': session.tracker,
    if (session.credit case final credit?)
      'credit': {
        'source': credit.source,
        'url': credit.url,
        'contributor': credit.contributor,
        'contributorUrl': credit.contributorUrl,
      },
    'singers': [
      for (final s in session.singers) {'id': s.id, 'name': s.name, 'group': s.isGroup},
    ],
    'lines': [
      for (final line in session.lines)
        {
          't': line.text,
          's': line.time,
          if (line.singer != null) 'v': line.singer,
          'w': [
            for (final w in line.words) [w.text, w.time, w.end, if (w.joinsNext || w.background) _flags(w)],
          ],
        },
    ],
  };

  static SyncSession decode(Map<String, Object?> json) => SyncSession(
    mode: SyncMode.values.byName(json['mode']! as String),
    loadedSynced: json['loadedSynced']! as bool,
    activeLine: json['activeLine']! as int,
    tracker: (json['tracker']! as num).toDouble(),
    credit: switch (json['credit']) {
      final Map<String, Object?> c => LyricsCredit(
        source: c['source']! as String,
        url: c['url']! as String,
        contributor: c['contributor'] as String?,
        contributorUrl: c['contributorUrl'] as String?,
      ),
      _ => null,
    },
    singers: [
      for (final s in (json['singers'] as List? ?? const []).cast<Map<String, Object?>>())
        Singer(s['id']! as String, s['name']! as String, isGroup: s['group'] == true),
    ].nonEmptyOr(Singer.defaults),
    lines: [
      for (final line in (json['lines']! as List).cast<Map<String, Object?>>())
        LyricLine(
          text: line['t']! as String,
          time: (line['s'] as num?)?.toDouble(),
          singer: line['v'] as String?,
          words: [
            for (final w in (line['w']! as List).cast<List<Object?>>())
              Word(
                w[0]! as String,
                time: (w[1] as num?)?.toDouble(),
                end: (w[2] as num?)?.toDouble(),
                joinsNext: w.length > 3 && (w[3]! as String).contains('j'),
                background: w.length > 3 && (w[3]! as String).contains('b'),
              ),
          ],
        ),
    ],
  );

  static String _flags(Word w) => '${w.joinsNext ? 'j' : ''}${w.background ? 'b' : ''}';
}

extension<T> on List<T> {
  List<T> nonEmptyOr(List<T> fallback) => isEmpty ? fallback : this;
}
