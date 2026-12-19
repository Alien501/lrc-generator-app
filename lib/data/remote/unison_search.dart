import '../../domain/entities/lyrics_credit.dart';
import '../../domain/entities/lyrics_result.dart';
import '../../domain/repositories/lyrics_search.dart';
import '../../domain/search/result_ranking.dart';
import 'remote_json.dart';

/// Unison, Better Lyrics' community database. Its license asks that both Unison and the person
/// who submitted the lyrics are credited next to them.
class UnisonSearch implements LyricsSearch {
  UnisonSearch(this._remote);

  static const _host = 'unison.betterlyrics.org';

  final RemoteJson _remote;

  @override
  LyricsProvider get provider => LyricsProvider.unison;

  @override
  Future<List<LyricsResult>> search(String query) async {
    final body = await _remote.get(
      Uri.https(_host, '/lyrics/search', {'q': query}),
      provider: provider.label,
    ) as Map<String, Object?>?;
    final rows = (body?['data'] as List?) ?? const [];
    return [for (final row in rows.cast<Map<String, Object?>>()) _toResult(row)];
  }

  LyricsResult _toResult(Map<String, Object?> row) {
    final videoId = row['videoId'] as String?;
    final submitter = row['submitter'] as Map<String, Object?>?;
    final keyId = submitter?['keyId'] as String?;
    return LyricsResult(
      provider: provider,
      id: '${row['id']}',
      title: decodeEntities(row['song'] as String?),
      artist: decodeEntities(row['artist'] as String?),
      album: decodeEntities(row['album'] as String?),
      duration: (row['duration'] as num?)?.toDouble(),
      timing: switch (row['syncType']) {
        'richsync' => ResultTiming.word,
        'linesync' => ResultTiming.line,
        _ => ResultTiming.plain,
      },
      credit: LyricsCredit(
        source: 'Lyrics from Unison',
        url: videoId == null ? 'https://$_host' : 'https://$_host/song/$videoId',
        contributor: submitter?['displayName'] as String?,
        contributorUrl: keyId == null ? null : 'https://$_host/curator/$keyId',
      ),
    );
  }

  @override
  Future<FetchedLyrics> fetch(LyricsResult result) async {
    final body =
        await _remote.get(Uri.https(_host, '/lyrics/${result.id}'), provider: provider.label) as Map<String, Object?>?;
    final data = body?['data'] as Map<String, Object?>?;
    final content = data?['lyrics'] as String?;
    if (content == null || content.trim().isEmpty) throw const LyricsSearchException('Unison has no lyrics for this.');
    return FetchedLyrics(
      content: content,
      extension: switch (data?['format']) {
        'ttml' => 'ttml',
        'lrc' => 'lrc',
        _ => 'txt',
      },
      credit: result.credit,
    );
  }
}
