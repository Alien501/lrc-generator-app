import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/theme/app_theme.dart';
import 'package:lrc_generator/domain/entities/lyrics_credit.dart';
import 'package:lrc_generator/domain/entities/lyrics_result.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/repositories/lyrics_search.dart';
import 'package:lrc_generator/domain/repositories/lyrics_store.dart';
import 'package:lrc_generator/domain/repositories/screen_awake.dart';
import 'package:lrc_generator/presentation/batch/batch_controller.dart';
import 'package:lrc_generator/presentation/batch/batch_screen.dart';
import 'package:lrc_generator/presentation/library/library_controller.dart';
import 'package:lrc_generator/presentation/providers.dart';

Song _song(int id, String title) => Song(
  id: id,
  title: title,
  artist: 'Harbour',
  album: '',
  path: '/m/$id.mp3',
  duration: const Duration(seconds: 200),
);

final _bells = _song(1, 'Bells');
final _unsure = _song(2, 'A Very Long Song Name That Goes On And On And On For Ever');
final _synced = _song(3, 'Synced');

class _Library extends LibraryController {
  @override
  Future<LibraryState> build() async => Songs(
    [_bells, _unsure, _synced],
    statuses: {
      _bells.path: LyricsStatus.missing,
      _unsure.path: LyricsStatus.missing,
      _synced.path: const LyricsStatus(LyricsSource.lrcFile, LyricsTiming.synced),
    },
  );
}

class _Search implements LyricsSearch {
  @override
  LyricsProvider get provider => LyricsProvider.lrclib;

  @override
  Future<List<LyricsResult>> search(String query) async => [
    for (final song in [_bells, _unsure])
      if (query.startsWith(song.title))
        LyricsResult(
          provider: provider,
          id: '${song.id}',
          title: song.title,
          artist: 'Harbour',
          album: '',
          timing: ResultTiming.line,
          duration: song == _bells ? 200 : 100,
          credit: const LyricsCredit(source: 'Lyrics from LRCLIB', url: ''),
        ),
  ];

  @override
  Future<FetchedLyrics> fetch(LyricsResult result) async =>
      FetchedLyrics(content: '[01:05.00]Ring out', extension: 'lrc', credit: result.credit);
}

class _Store implements LyricsStore {
  final saved = <Song, String>{};

  @override
  Future<String> saveBesideSong(Song song, String content, {required String extension}) async => saved[song] = content;
  @override
  Future<StoredLyrics> find(Song song) async =>
      StoredLyrics(text: saved[song] ?? '', source: LyricsSource.lrcFile, timing: LyricsTiming.synced);
  @override
  Future<void> embedInTags(Song song, String lrc) async {}
  @override
  Future<bool> saveAs(Song song, String content, {required String extension}) async => false;
  @override
  Future<void> share(Song song, String content, {required String extension}) async {}
}

class _Screen implements ScreenAwake {
  @override
  Future<void> keepOn(bool on) async {}
}

void main() {
  testWidgets('choose, download, preview and review on a small phone', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _Store();
    final container = ProviderContainer(
      overrides: [
        libraryProvider.overrideWith(_Library.new),
        lyricsSearchesProvider.overrideWithValue([_Search()]),
        lyricsStoreProvider.overrideWithValue(store),
        screenAwakeProvider.overrideWithValue(_Screen()),
        batchWaitProvider.overrideWithValue((_) async {}),
      ],
    );
    addTearDown(container.dispose);
    await container.read(libraryProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: buildAppTheme(Brightness.light), home: const BatchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final chips = find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal).first;
    Future<void> filter(String label, {required double towards}) async {
      await tester.dragUntilVisible(find.text(label), chips, Offset(towards, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    // A filter lists only the songs that match it, all selected.
    expect(find.text('2 of 2 selected'), findsOneWidget);
    expect(find.text('Synced'), findsNothing);

    // Seeing every song does not select the ones that have lyrics; doing so warns.
    await filter('All songs', towards: -60);
    expect(find.text('2 of 3 selected'), findsOneWidget);
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    expect(find.text('1 already has lyrics, which may be replaced.'), findsOneWidget);

    // What is hidden again is not downloaded.
    await filter('Without lyrics', towards: 60);
    expect(find.text('Find lyrics for 2 songs'), findsOneWidget);

    await tester.tap(find.text('Find lyrics for 2 songs'));
    await tester.pumpAndSettle();
    expect(find.text('1 saved · 1 to review'), findsOneWidget);
    expect(store.saved.keys, [_bells]);

    // The unsure one can be previewed, timed or plain, and used from there.
    await tester.tap(find.byTooltip('Preview lyrics').first);
    await tester.pumpAndSettle();
    expect(find.text('1:05'), findsOneWidget);
    await tester.tap(find.text('Plain'));
    await tester.pumpAndSettle();
    expect(find.text('1:05'), findsNothing);
    expect(find.text('Ring out'), findsOneWidget);
    await tester.tap(find.text('Use these lyrics'));
    await tester.pumpAndSettle();
    expect(find.text('2 saved'), findsOneWidget);

    // Saved ones can be looked at too.
    await tester.tap(find.byTooltip('Preview lyrics').first);
    await tester.pumpAndSettle();
    expect(find.text('Ring out'), findsOneWidget);
  });
}
