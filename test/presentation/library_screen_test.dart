import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/theme/app_theme.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/library/library_index.dart';
import 'package:lrc_generator/domain/repositories/incoming_audio.dart';
import 'package:lrc_generator/domain/repositories/library_cache.dart';
import 'package:lrc_generator/domain/repositories/lyrics_status_scanner.dart';
import 'package:lrc_generator/domain/repositories/song_library.dart';
import 'package:lrc_generator/domain/repositories/storage_permission.dart';
import 'package:lrc_generator/presentation/library/library_screen.dart';
import 'package:lrc_generator/presentation/providers.dart';

class _Granted implements StoragePermission {
  @override
  Future<bool> isGranted() async => true;

  @override
  Future<bool> request() async => true;

  @override
  Future<void> openSystemSettings() async {}
}

Song _song(int id, String title) =>
    Song(id: id, title: title, artist: 'Artist', album: '', path: '/music/$title.mp3', duration: Duration.zero);

final _songs = [_song(1, 'Has LRC'), _song(2, 'Has Tags'), _song(3, 'Bare')];

class _NothingIncoming implements IncomingAudio {
  @override
  Stream<Song> get songs => const Stream.empty();
}

class _Library implements SongLibrary {
  @override
  Future<List<Song>> songs() async => _songs;
}

LyricsStatus _statusOf(Song song) => switch (song.id) {
  1 => const LyricsStatus(LyricsSource.lrcFile, LyricsTiming.synced),
  2 => const LyricsStatus(LyricsSource.tags, LyricsTiming.plain),
  _ => LyricsStatus.missing,
};

class _Scanner implements LyricsStatusScanner {
  @override
  Future<Map<String, int>> lyricsFileStamps(List<String> paths) async => {for (final p in paths) p: 0};

  @override
  Future<List<LyricsStatus>> statuses(List<Song> songs) async => songs.map(_statusOf).toList();
}

class _NoCache implements LibraryCache {
  @override
  Future<List<IndexedSong>> load() async => const [];

  @override
  Future<void> save(List<IndexedSong> songs) async {}
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storagePermissionProvider.overrideWithValue(_Granted()),
        songLibraryProvider.overrideWithValue(_Library()),
        lyricsStatusScannerProvider.overrideWithValue(_Scanner()),
        libraryCacheProvider.overrideWithValue(_NoCache()),
        incomingAudioProvider.overrideWithValue(_NothingIncoming()),
        draftIdentitiesProvider.overrideWith((ref) async => {'/music/Bare.mp3'}),
        artworkProvider.overrideWith((ref, song) async => null),
      ],
      child: MaterialApp(theme: buildAppTheme(Brightness.light), home: const LibraryScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('filter buttons narrow the list by its lyrics', (tester) async {
    await _pump(tester);

    expect(find.text('Synced'), findsOneWidget);
    expect(find.text('.lrc'), findsOneWidget);
    expect(find.text('Not synced'), findsOneWidget);
    expect(find.text('tags'), findsOneWidget);
    expect(find.textContaining('Draft · '), findsOneWidget);

    List<String> shown() => [
      for (final s in _songs)
        if (find.text(s.title).evaluate().isNotEmpty) s.title,
    ];
    Future<void> choose(String button, String option) async {
      await tester.tap(find.text(button).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }

    await choose('Lyrics', 'Synced');
    expect(shown(), ['Has LRC']);
    await choose('Synced', 'No lyrics');
    expect(shown(), ['Bare']);
    await choose('No lyrics', 'Any');
    await choose('Kept in', 'In tags');
    expect(shown(), ['Has Tags']);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(shown(), ['Has LRC', 'Has Tags', 'Bare']);
  });

  testWidgets('picking songs for lyrics, quickly picking those without any', (tester) async {
    await _pump(tester);

    await tester.longPress(find.text('Has LRC'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('Find lyrics for 1'), findsOneWidget);

    await tester.tap(find.text('No lyrics (1)'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);

    await tester.tap(find.text('Find lyrics for 3'));
    await tester.pumpAndSettle();
    expect(find.text('Find lyrics for 3 songs'), findsOneWidget);
  });
}
