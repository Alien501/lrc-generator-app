import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/batch/batch_output.dart';
import 'package:lrc_generator/domain/batch/song_match.dart';
import 'package:lrc_generator/domain/entities/lyrics_credit.dart';
import 'package:lrc_generator/domain/entities/lyrics_result.dart';
import 'package:lrc_generator/domain/entities/song.dart';

const _song = SongFacts(title: 'Evening Bells', artist: 'The Harbour', duration: 200);

LyricsResult _result({
  String title = 'Evening Bells',
  String artist = 'Harbour',
  double? duration = 201,
  ResultTiming timing = ResultTiming.line,
}) => LyricsResult(
  provider: LyricsProvider.lrclib,
  id: '1',
  title: title,
  artist: artist,
  album: '',
  timing: timing,
  duration: duration,
  credit: const LyricsCredit(source: 'Lyrics from LRCLIB', url: ''),
);

void main() {
  group('matching', () {
    test('is only sure of the same title, artist, version and length', () {
      expect(isSure(_song, _result()), isTrue);
      expect(isSure(_song, _result(title: 'Evening Bells (feat. Mira)')), isTrue);
      expect(isSure(_song, _result(duration: 240)), isFalse);
      expect(isSure(_song, _result(duration: null)), isFalse);
      expect(isSure(_song, _result(artist: 'Someone Else')), isFalse);
      expect(isSure(_song, _result(title: 'Evening Bells (Live)')), isFalse);
      expect(isSure(const SongFacts(title: 'Evening Bells', artist: '', duration: 200), _result()), isFalse);
    });

    test('compares titles in any script, vowel signs included', () {
      const tamil = SongFacts(title: 'கண்ணே', artist: 'Harbour', duration: 200);
      expect(isSure(tamil, _result(title: 'கண்ணே')), isTrue);
      expect(isSure(tamil, _result(title: 'கண்ணா')), isFalse);
      const accented = SongFacts(title: 'Café Größe', artist: 'Harbour', duration: 200);
      expect(isSure(accented, _result(title: 'Cafe Große')), isTrue);
    });

    test('never saves untimed lyrics unasked, but offers them', () {
      final matches = matchesFor(_song, [_result(timing: ResultTiming.plain)]);

      expect(matches.sure, isEmpty);
      expect(matches.possible, hasLength(1));
    });

    test('reads the file name when a song has no tags', () {
      Song untagged(String title) => Song(
        id: 1,
        title: title,
        artist: Song.unknownArtist,
        album: '',
        path: '/m/a.mp3',
        duration: const Duration(seconds: 200),
      );

      final facts = SongFacts.of(untagged('The Harbour - Evening_Bells'));
      expect((facts.artist, facts.title, facts.query), ('The Harbour', 'Evening Bells', 'Evening Bells The Harbour'));
      expect(SongFacts.of(untagged('03. Evening Bells.mp3')).title, 'Evening Bells');
      expect(SongFacts.of(untagged('99 Lanterns')).title, '99 Lanterns');
    });
  });

  group('converting', () {
    const credit = LyricsCredit(source: 'Lyrics from Unison', url: '', contributor: 'Mira');
    const fetched = FetchedLyrics(
      content: '[00:01.00]<00:01.00>Slow<00:01.50>',
      extension: 'lrc',
      credit: credit,
    );

    test('line by line has no word times, and keeps the credit', () {
      final (:extension, :content) = convertLyrics(fetched, _song, BatchFormat.line)!;

      expect(extension, 'lrc');
      expect(content, contains('[by:Lyrics from Unison, by Mira]'));
      expect(content, contains('[00:01.000]Slow'));
      expect(content, isNot(contains('<')));
    });

    test('keeps word times when asked, makes TTML, and refuses untimed text', () {
      expect(convertLyrics(fetched, _song, BatchFormat.word)!.content, contains('<00:01.000>Slow'));
      expect(convertLyrics(fetched, _song, BatchFormat.ttml)!.content, contains('<tt'));
      const plain = FetchedLyrics(content: 'Slow', extension: 'txt', credit: credit);
      expect(convertLyrics(plain, _song, BatchFormat.line), isNull);
    });
  });
}
