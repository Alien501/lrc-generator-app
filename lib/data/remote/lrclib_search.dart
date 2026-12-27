import '../../domain/entities/lyrics_credit.dart';
import '../../domain/entities/lyrics_result.dart';
import '../../domain/repositories/lyrics_search.dart';
import '../../domain/search/result_ranking.dart';
import 'remote_json.dart';

/// lrclib.net: free and open. Search results already carry the lyrics, so fetching usually needs no request.
class LrclibSearch implements LyricsSearch {
  LrclibSearch(this._remote);

  final RemoteJson _remote;
  final _lyrics = <String, String>{};

  /// A batch of songs brings in thousands of results; older ones are asked for again if needed.
  static const _keepAtMost = 400;

  @override
  LyricsProvider get provider => LyricsProvider.lrclib;

  static const _credit = LyricsCredit(source: 'Lyrics from LRCLIB', url: 'https://lrclib.net');

  @override
  Future<List<LyricsResult>> search(String query) async {
    final uri = Uri.https('lrclib.net', '/api/search', {'q': query});
    final rows = (await _remote.get(uri, provider: provider.label) as List?) ?? const [];
    return [
      for (final row in rows.cast<Map<String, Object?>>())
        if (row['instrumental'] != true && _keep(row)) _toResult(row),
    ];
  }

  bool _keep(Map<String, Object?> row) {
    final lyrics = row['syncedLyrics'] as String? ?? row['plainLyrics'] as String?;
    if (lyrics == null || lyrics.trim().isEmpty) return false;
    if (_lyrics.length >= _keepAtMost) _lyrics.remove(_lyrics.keys.first);
    _lyrics['${row['id']}'] = lyrics;
    return true;
  }

  LyricsResult _toResult(Map<String, Object?> row) => LyricsResult(
    provider: provider,
    id: '${row['id']}',
    title: decodeEntities(row['trackName'] as String?),
    artist: decodeEntities(row['artistName'] as String?),
    album: decodeEntities(row['albumName'] as String?),
    duration: (row['duration'] as num?)?.toDouble(),
    timing: row['syncedLyrics'] != null ? ResultTiming.line : ResultTiming.plain,
    credit: _credit,
  );

  @override
  Future<FetchedLyrics> fetch(LyricsResult result) async {
    if (!_lyrics.containsKey(result.id)) {
      final uri = Uri.https('lrclib.net', '/api/get/${result.id}');
      final row = await _remote.get(uri, provider: provider.label) as Map<String, Object?>?;
      if (row == null || !_keep(row)) throw const LyricsSearchException('LRCLIB has no lyrics for this song.');
    }
    final content = _lyrics[result.id]!;
    return FetchedLyrics(
      content: content,
      extension: result.timing == ResultTiming.plain ? 'txt' : 'lrc',
      credit: result.credit,
    );
  }
}
