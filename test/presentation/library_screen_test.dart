import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/theme/app_theme.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/repositories/incoming_audio.dart';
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

StoredLyrics _storedFor(Song song) => switch (song.id) {
  1 => const StoredLyrics(text: '[00:01.00]a', source: LyricsSource.lrcFile, timing: LyricsTiming.synced),
  2 => const StoredLyrics(text: 'a', source: LyricsSource.tags, timing: LyricsTiming.plain),
  _ => StoredLyrics.missing,
};

void main() {
  testWidgets('filter chips narrow the list by where the lyrics are', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storagePermissionProvider.overrideWithValue(_Granted()),
          songLibraryProvider.overrideWithValue(_Library()),
          storedLyricsProvider.overrideWith((ref, song) async => _storedFor(song)),
          incomingAudioProvider.overrideWithValue(_NothingIncoming()),
          draftIdentitiesProvider.overrideWith((ref) async => {'/music/Bare.mp3'}),
          artworkProvider.overrideWith((ref, song) async => null),
        ],
        child: MaterialApp(theme: buildAppTheme(Brightness.light), home: const LibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Synced · .lrc'), findsOneWidget);
    expect(find.text('Plain · Tags'), findsOneWidget);
    expect(find.text('In progress'), findsOneWidget);

    Future<List<String>> showWith(String chip) async {
      await tester.tap(find.text(chip));
      await tester.pumpAndSettle();
      return [
        for (final s in _songs)
          if (find.text(s.title).evaluate().isNotEmpty) s.title,
      ];
    }

    expect(await showWith('With lyrics'), ['Has LRC', 'Has Tags']);
    expect(await showWith('Lyrics file'), ['Has LRC']);
    expect(await showWith('Embedded'), ['Has Tags']);
    expect(await showWith('No lyrics'), ['Bare']);
    expect(await showWith('All'), ['Has LRC', 'Has Tags', 'Bare']);
  });
}
