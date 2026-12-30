import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/theme/app_theme.dart';
import 'package:lrc_generator/domain/entities/lyrics_result.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/repositories/lyrics_search.dart';
import 'package:lrc_generator/presentation/fetch/fetch_sheet.dart';
import 'package:lrc_generator/presentation/providers.dart';

class _NoResults implements LyricsSearch {
  _NoResults(this.provider);

  @override
  final LyricsProvider provider;

  @override
  Future<List<LyricsResult>> search(String query) async => const [];

  @override
  Future<FetchedLyrics> fetch(LyricsResult result) => throw UnimplementedError();
}

void main() {
  testWidgets('the web search buttons fit a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lyricsSearchesProvider.overrideWithValue([for (final p in LyricsProvider.values) _NoResults(p)]),
        ],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const Scaffold(
            body: FetchSheet(
              song: Song(
                id: 1,
                title: 'One Sun One Moon',
                artist: 'Anirudh Ravichander',
                album: '',
                path: '/a.mp3',
                duration: Duration.zero,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Musixmatch'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
