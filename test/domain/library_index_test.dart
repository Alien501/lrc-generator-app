import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/data/library/file_library_cache.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/formats/timing_detection.dart';
import 'package:lrc_generator/domain/library/library_index.dart';

Song _song(String name, {String version = '1:100'}) => Song(
  id: name.hashCode,
  title: name,
  artist: 'A',
  album: '',
  path: '/m/$name.mp3',
  duration: Duration.zero,
  version: version,
);

const _synced = LyricsStatus(LyricsSource.lrcFile, LyricsTiming.synced);

void main() {
  group('detectTiming', () {
    test('finds LRC line and word stamps, and TTML timing, without parsing', () {
      expect(detectTiming('[00:12.50]Hello'), LyricsTiming.synced);
      expect(detectTiming('Hi <00:01.20>there'), LyricsTiming.synced);
      expect(detectTiming('<tt><body><p begin="1.0">Hi</p></body></tt>'), LyricsTiming.synced);
      expect(detectTiming('<tt><body><p>Hi</p></body></tt>'), LyricsTiming.plain);
      expect(detectTiming('[ar:Someone]\nJust words'), LyricsTiming.plain);
      expect(detectTiming('  \n'), LyricsTiming.none);
    });
  });

  group('planRefresh', () {
    test('keeps unchanged songs and re-checks new, edited and re-lyriced ones', () {
      final cached = [
        IndexedSong(song: _song('same'), lyricsFileStamp: 5, status: _synced),
        IndexedSong(song: _song('edited'), lyricsFileStamp: 0, status: _synced),
        IndexedSong(song: _song('new lrc'), lyricsFileStamp: 0, status: LyricsStatus.missing),
        IndexedSong(song: _song('removed'), lyricsFileStamp: 0, status: _synced),
      ];
      final current = [_song('same'), _song('edited', version: '2:100'), _song('new lrc'), _song('brand new')];
      final stamps = {'/m/same.mp3': 5, '/m/edited.mp3': 0, '/m/new lrc.mp3': 9, '/m/brand new.mp3': 0};

      final plan = planRefresh(current: current, cached: cached, lyricsFileStamps: stamps);

      expect(plan.unchanged.map((e) => e.song.title), ['same']);
      expect(plan.unchanged.single.status, _synced);
      expect(plan.toCheck.map((s) => s.title), ['edited', 'new lrc', 'brand new']);
    });

    test('a renamed title is picked up for unchanged songs', () {
      final cached = [IndexedSong(song: _song('old'), lyricsFileStamp: 0, status: _synced)];
      final renamed = Song(
        id: 1,
        title: 'New title',
        artist: 'A',
        album: '',
        path: '/m/old.mp3',
        duration: Duration.zero,
        version: '1:100',
      );

      final plan = planRefresh(current: [renamed], cached: cached, lyricsFileStamps: {'/m/old.mp3': 0});

      expect(plan.unchanged.single.song.title, 'New title');
    });
  });

  group('library cache file', () {
    test('an index survives being written and read back', () {
      final songs = [IndexedSong(song: _song('a'), lyricsFileStamp: 42, status: _synced)];

      final again = FileLibraryCache.decode(FileLibraryCache.encode(songs));

      expect(again.single.song.path, '/m/a.mp3');
      expect(again.single.song.version, '1:100');
      expect(again.single.lyricsFileStamp, 42);
      expect(again.single.status, _synced);
    });

    test('a damaged index reads as empty, so the library is indexed afresh', () {
      expect(FileLibraryCache.decode('{not json'), isEmpty);
      expect(FileLibraryCache.decode('{"version": 0, "songs": []}'), isEmpty);
    });
  });
}
