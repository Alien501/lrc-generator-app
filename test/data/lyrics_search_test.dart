import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lrc_generator/data/remote/lrc_red_search.dart';
import 'package:lrc_generator/data/remote/lrclib_search.dart';
import 'package:lrc_generator/data/remote/remote_json.dart';
import 'package:lrc_generator/data/remote/unison_search.dart';
import 'package:lrc_generator/domain/entities/lyrics_credit.dart';
import 'package:lrc_generator/domain/entities/lyrics_result.dart';
import 'package:lrc_generator/domain/repositories/lyrics_search.dart';
import 'package:lrc_generator/domain/search/result_ranking.dart';

RemoteJson _serve(Map<String, Object> routes, {List<http.Request>? seen}) => RemoteJson(
  MockClient((request) async {
    seen?.add(request);
    final body = routes[request.url.path];
    if (body == null) return http.Response('', 404);
    return http.Response.bytes(utf8.encode(body is String ? body : jsonEncode(body)), 200);
  }),
);

void main() {
  test('LRCLIB: results carry their lyrics, so fetching needs no second request', () async {
    final seen = <http.Request>[];
    final search = LrclibSearch(
      _serve({
        '/api/search': [
          {
            'id': 7,
            'trackName': 'Song',
            'artistName': 'Band',
            'albumName': 'LP',
            'duration': 200.0,
            'instrumental': false,
            'syncedLyrics': '[00:01.00]Hi',
            'plainLyrics': 'Hi',
          },
          {'id': 8, 'trackName': 'Intro', 'artistName': 'Band', 'instrumental': true},
        ],
      }, seen: seen),
    );

    final results = await search.search('song band');
    final fetched = await search.fetch(results.single);

    expect(results.single.timing, ResultTiming.line);
    expect(results.single.matchesLength(201.5), isTrue);
    expect(fetched.content, '[00:01.00]Hi');
    expect(fetched.extension, 'lrc');
    expect(seen.single.headers['User-Agent'], RemoteJson.userAgent);
  });

  test('LRC.RED: found by ISRC, downloaded as TTML, credited with a link to the song', () async {
    final search = LrcRedSearch(
      _serve({
        '/search.json': {
          'hits': [
            {
              'isrc': 'GBUM71029604',
              'title': 'Bohemian Rhapsody',
              'artist': 'Queen',
              'album': 'A Night at the Opera',
              'duration': 356.52,
            },
          ],
          'next': 'p24',
        },
        '/s/GBUM71029604.ttml': '<tt xmlns="http://www.w3.org/ns/ttml"></tt>',
      }),
    );

    final result = (await search.search('bohemian')).single;
    final fetched = await search.fetch(result);

    expect(result.credit.url, 'https://lrc.red/s/GBUM71029604');
    expect(fetched.extension, 'ttml');
    expect(fetched.content, startsWith('<tt'));
  });

  test('Unison: credits both Unison and the person who submitted the lyrics', () async {
    final search = UnisonSearch(
      _serve({
        '/lyrics/search': {
          'success': true,
          'data': [
            {
              'id': 26067,
              'videoId': 'BSTsnWoslP4',
              'song': 'Bohemian Rhapsody',
              'artist': 'Queen',
              'duration': 354,
              'format': 'ttml',
              'syncType': 'richsync',
              'submitter': {'keyId': 'abc', 'displayName': 'NooBot'},
            },
          ],
        },
        '/lyrics/26067': {
          'success': true,
          'data': {'lyrics': '<tt xmlns="http://www.w3.org/ns/ttml"></tt>', 'format': 'ttml'},
        },
      }),
    );

    final result = (await search.search('bohemian')).single;
    final fetched = await search.fetch(result);

    expect(result.timing, ResultTiming.word);
    expect(result.credit.source, 'Lyrics from Unison');
    expect(result.credit.url, 'https://unison.betterlyrics.org/song/BSTsnWoslP4');
    expect(result.credit.contributor, 'NooBot');
    expect(result.credit.contributorUrl, 'https://unison.betterlyrics.org/curator/abc');
    expect(fetched.extension, 'ttml');
  });

  test('a busy provider says so', () async {
    final search = UnisonSearch(RemoteJson(MockClient((_) async => http.Response('', 429))));

    expect(search.search('x'), throwsA(isA<LyricsSearchException>()));
  });

  test('results rank the right length first, then the richest timing', () {
    LyricsResult result(String id, ResultTiming timing, double duration) => LyricsResult(
      provider: LyricsProvider.lrclib,
      id: id,
      title: id,
      artist: '',
      album: '',
      timing: timing,
      duration: duration,
      credit: const LyricsCredit(source: '', url: ''),
    );

    final order = ranked([
      result('plain-right-length', ResultTiming.plain, 200),
      result('word-wrong-length', ResultTiming.word, 150),
      result('word-right-length', ResultTiming.word, 201),
    ], 200);

    expect(order.map((r) => r.id), ['word-right-length', 'plain-right-length', 'word-wrong-length']);
  });

  test('the exact title comes first, ahead of results that only share its words', () {
    LyricsResult result(String title, String artist, ResultTiming timing) => LyricsResult(
      provider: LyricsProvider.lrclib,
      id: '$title$artist',
      title: title,
      artist: artist,
      album: '',
      timing: timing,
      credit: const LyricsCredit(source: '', url: ''),
    );

    final order = ranked(
      [
        result('No One', 'The Sun and Moon', ResultTiming.word),
        result('One Moon, One Sun', 'T-STONE', ResultTiming.word),
        result('One Sun One Moon (From "Jailer 2")', 'Anirudh Ravichander', ResultTiming.line),
      ],
      0,
      query: 'One Sun One Moon',
    );

    expect(order.first.artist, 'Anirudh Ravichander');
  });

  test('HTML entities in titles are decoded', () {
    expect(decodeEntities('One Sun One Moon (From &quot;Jailer 2&quot;)'), 'One Sun One Moon (From "Jailer 2")');
  });
}
