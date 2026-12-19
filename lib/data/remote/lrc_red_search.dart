import '../../domain/entities/lyrics_credit.dart';
import '../../domain/entities/lyrics_result.dart';
import '../../domain/repositories/lyrics_search.dart';
import '../../domain/search/result_ranking.dart';
import 'remote_json.dart';

/// lrc.red: every song lives at its ISRC and is stored as TTML, word-timed where possible.
class LrcRedSearch implements LyricsSearch {
  LrcRedSearch(this._remote);

  final RemoteJson _remote;

  @override
  LyricsProvider get provider => LyricsProvider.lrcRed;

  @override
  Future<List<LyricsResult>> search(String query) async {
    final uri = Uri.https('lrc.red', '/search.json', {'q': query});
    final body = await _remote.get(uri, provider: provider.label) as Map<String, Object?>?;
    final hits = (body?['hits'] as List?) ?? const [];
    return [
      for (final hit in hits.cast<Map<String, Object?>>())
        if (hit['isrc'] case final String isrc)
          LyricsResult(
            provider: provider,
            id: isrc,
            title: decodeEntities(hit['title'] as String?),
            artist: decodeEntities(hit['artist'] as String?),
            album: decodeEntities(hit['album'] as String?),
            duration: (hit['duration'] as num?)?.toDouble(),
            coverUrl: hit['cover'] as String?,
            timing: ResultTiming.unknown,
            credit: LyricsCredit(source: 'Lyrics from LRC.RED', url: 'https://lrc.red/s/$isrc'),
          ),
    ];
  }

  @override
  Future<FetchedLyrics> fetch(LyricsResult result) async {
    final ttml = await _remote.getText(Uri.https('lrc.red', '/s/${result.id}.ttml'), provider: provider.label);
    if (ttml == null) throw const LyricsSearchException('LRC.RED has no lyrics for this song.');
    return FetchedLyrics(content: ttml, extension: 'ttml', credit: result.credit);
  }
}
