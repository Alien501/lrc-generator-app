import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/library/library_index.dart';
import 'package:lrc_generator/domain/library/song_view.dart';
import 'package:lrc_generator/domain/repositories/library_cache.dart';
import 'package:lrc_generator/domain/repositories/lyrics_status_scanner.dart';
import 'package:lrc_generator/domain/repositories/song_library.dart';
import 'package:lrc_generator/domain/repositories/storage_permission.dart';
import 'package:lrc_generator/presentation/library/library_controller.dart';
import 'package:lrc_generator/presentation/providers.dart';

class _Granted implements StoragePermission {
  @override
  Future<bool> isGranted() async => true;
  @override
  Future<bool> request() async => true;
  @override
  Future<void> openSystemSettings() async {}
}

class _Library implements SongLibrary {
  _Library(this.current);

  List<Song> current;

  @override
  Future<List<Song>> songs() async => current;
}

/// Even-numbered songs have a synced .lrc; the rest have nothing. Records every song it checks.
class _Scanner implements LyricsStatusScanner {
  final checked = <String>[];
  var calls = 0;
  var stamp = 0;

  @override
  Future<Map<String, int>> lyricsFileStamps(List<String> paths) async => {for (final p in paths) p: stamp};

  @override
  Future<List<LyricsStatus>> statuses(List<Song> songs) async {
    calls++;
    checked.addAll(songs.map((s) => s.title));
    return [
      for (final s in songs)
        s.id.isEven ? const LyricsStatus(LyricsSource.lrcFile, LyricsTiming.synced) : LyricsStatus.missing,
    ];
  }
}

class _Cache implements LibraryCache {
  List<IndexedSong> saved = const [];

  @override
  Future<List<IndexedSong>> load() async => saved;

  @override
  Future<void> save(List<IndexedSong> songs) async => saved = songs;
}

List<Song> _songs(int count, {String version = '1'}) => [
  for (var i = 0; i < count; i++)
    Song(id: i, title: 'Song $i', artist: '', album: '', path: '/m/$i.mp3', duration: Duration.zero, version: version),
];

void main() {
  late _Library library;
  late _Scanner scanner;
  late _Cache cache;
  late ProviderContainer container;

  ProviderContainer start() {
    final c = ProviderContainer(
      overrides: [
        storagePermissionProvider.overrideWithValue(_Granted()),
        songLibraryProvider.overrideWithValue(library),
        lyricsStatusScannerProvider.overrideWithValue(scanner),
        libraryCacheProvider.overrideWithValue(cache),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<Songs> settled(ProviderContainer c) async {
    await c.read(libraryProvider.future);
    for (var i = 0; i < 200; i++) {
      await Future<void>.delayed(Duration.zero);
      final state = c.read(libraryProvider).value;
      if (state is Songs && state.checking == null) return state;
    }
    fail('library never finished checking');
  }

  setUp(() {
    library = _Library(_songs(3));
    scanner = _Scanner();
    cache = _Cache();
    container = start();
  });

  test('the first launch checks every song once and saves the index', () async {
    final songs = await settled(container);

    expect(scanner.checked, ['Song 0', 'Song 1', 'Song 2']);
    expect(songs.statusOf(library.current[0])!.timing, LyricsTiming.synced);
    expect(cache.saved, hasLength(3));
    container.read(songViewProvider.notifier).set(const SongView(place: LyricsPlace.file));
    expect(container.read(visibleSongsProvider).map((s) => s.id), [0, 2]);
  });

  test('the next launch shows the cached library and checks nothing that has not changed', () async {
    await settled(container);
    scanner.checked.clear();

    final next = start();
    final shown = await next.read(libraryProvider.future);
    await settled(next);

    expect(shown, isA<Songs>());
    expect((shown as Songs).statusOf(library.current[2]), isNotNull);
    expect(scanner.checked, isEmpty);
  });

  test('only songs that changed are checked again, and removed songs drop out', () async {
    await settled(container);
    scanner.checked.clear();
    library.current = [
      library.current[0],
      Song(id: 1, title: 'Song 1', artist: '', album: '', path: '/m/1.mp3', duration: Duration.zero, version: '2'),
    ];

    final next = start();
    final songs = await settled(next);

    expect(scanner.checked, ['Song 1']);
    expect(songs.all, hasLength(2));
    expect(cache.saved.map((e) => e.song.path), ['/m/0.mp3', '/m/1.mp3']);
  });

  test('a big library is checked in batches, never all at once', () async {
    library.current = _songs(1000);
    final c = start();

    final songs = await settled(c);

    expect(scanner.calls, 25);
    expect(songs.statuses, hasLength(1000));
  });

  test('saving lyrics for one song re-checks just that song', () async {
    await settled(container);
    scanner.checked.clear();
    scanner.stamp = 7;

    await container.read(libraryProvider.notifier).refreshSong(library.current[1]);

    expect(scanner.checked, ['Song 1']);
    expect(cache.saved.firstWhere((e) => e.song.id == 1).lyricsFileStamp, 7);
  });
}
