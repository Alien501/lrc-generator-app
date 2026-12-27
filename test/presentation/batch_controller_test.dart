import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/batch/batch_output.dart';
import 'package:lrc_generator/domain/entities/lyrics_credit.dart';
import 'package:lrc_generator/domain/entities/lyrics_result.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/repositories/lyrics_search.dart';
import 'package:lrc_generator/domain/repositories/lyrics_store.dart';
import 'package:lrc_generator/domain/repositories/screen_awake.dart';
import 'package:lrc_generator/presentation/batch/batch_controller.dart';
import 'package:lrc_generator/presentation/library/library_controller.dart';
import 'package:lrc_generator/presentation/providers.dart';

const _credit = LyricsCredit(source: 'Lyrics from LRCLIB', url: '');

LyricsResult _result({String id = 'timed', String title = 'Bells', double duration = 200}) => LyricsResult(
  provider: LyricsProvider.lrclib,
  id: id,
  title: title,
  artist: 'Harbour',
  album: '',
  timing: ResultTiming.line,
  duration: duration,
  credit: _credit,
);

class _Search implements LyricsSearch {
  _Search(this.onSearch);

  Future<List<LyricsResult>> Function(String query) onSearch;

  @override
  LyricsProvider get provider => LyricsProvider.lrclib;

  @override
  Future<List<LyricsResult>> search(String query) => onSearch(query);

  @override
  Future<FetchedLyrics> fetch(LyricsResult result) async => FetchedLyrics(
    content: result.id == 'plain' ? 'No times' : '[00:01.00]Hi',
    extension: 'lrc',
    credit: result.credit,
  );
}

class _Store implements LyricsStore {
  final files = <String>[];
  final tagged = <String>[];

  @override
  Future<String> saveBesideSong(Song song, String content, {required String extension}) async {
    files.add('${song.title}.$extension');
    return '';
  }

  @override
  Future<void> embedInTags(Song song, String lrc) async => tagged.add(song.title);

  @override
  Future<StoredLyrics> find(Song song) async => StoredLyrics.missing;
  @override
  Future<bool> saveAs(Song song, String content, {required String extension}) async => false;
  @override
  Future<void> share(Song song, String content, {required String extension}) async {}
}

class _Library extends LibraryController {
  @override
  Future<LibraryState> build() async => const Songs([]);
}

class _Screen implements ScreenAwake {
  final changes = <bool>[];

  @override
  Future<void> keepOn(bool on) async => changes.add(on);
}

Song _song(int id, String title) => Song(
  id: id,
  title: title,
  artist: 'Harbour',
  album: '',
  path: '/m/$id.mp3',
  duration: const Duration(seconds: 200),
);

void main() {
  late _Store store;
  late _Screen screen;
  late List<Duration> waits;
  late ProviderContainer container;

  BatchController batchWith(Future<List<LyricsResult>> Function(String query) onSearch) {
    store = _Store();
    screen = _Screen();
    waits = [];
    container = ProviderContainer(
      overrides: [
        lyricsSearchesProvider.overrideWithValue([_Search(onSearch)]),
        lyricsStoreProvider.overrideWithValue(store),
        screenAwakeProvider.overrideWithValue(screen),
        libraryProvider.overrideWith(_Library.new),
        batchWaitProvider.overrideWithValue((d) async => waits.add(d)),
      ],
    );
    addTearDown(container.dispose);
    return container.read(batchProvider.notifier);
  }

  BatchState state() => container.read(batchProvider);
  List<Type> statuses() => [for (final s in state().songs) state().statusOf(s).runtimeType];

  test('saves sure matches, asks about others, and reports the rest', () async {
    final batch = batchWith(
      (query) async => switch (query) {
        'Bells Harbour' => [_result()],
        'Unsure Harbour' => [_result(title: 'Unsure', duration: 100)],
        _ => [],
      },
    );
    final unsure = _song(2, 'Unsure');
    await batch.start([_song(1, 'Bells'), unsure, _song(3, 'Nothing')]);

    expect(statuses(), [Saved, NeedsReview, NotFound]);
    expect(store.files, ['Bells.lrc']);
    expect(state().phase, BatchPhase.done);
    expect(screen.changes, [true, false]);

    await batch.accept(unsure, (state().statusOf(unsure) as NeedsReview).options.single);
    expect(store.files, ['Bells.lrc', 'Unsure.lrc']);
    expect(statuses(), [Saved, Saved, NotFound]);
  });

  test('can write into tags instead, which leaves out TTML', () async {
    final batch = batchWith((_) async => [_result()])
      ..setFormat(BatchFormat.ttml)
      ..setDestination(BatchDestination.tags);
    expect(state().format, BatchFormat.word);

    await batch.start([_song(1, 'Bells')]);
    expect(store.tagged, ['Bells']);
    expect(store.files, isEmpty);
  });

  test('tries the next sure match when the first has no timing after all', () async {
    await batchWith((_) async => [_result(id: 'plain'), _result()]).start([_song(1, 'Bells')]);

    expect(statuses(), [Saved]);
  });

  test('waits when a server is busy, and tries again', () async {
    var calls = 0;
    await batchWith((_) async {
      if (++calls == 1) throw const LyricsBusyException('busy');
      return [_result()];
    }).start([_song(1, 'Bells')]);

    expect(waits, contains(const Duration(seconds: 30)));
    expect(statuses(), [Saved]);
  });

  test('says failed, not "not found", when the servers cannot be reached', () async {
    var down = true;
    final batch = batchWith((_) async {
      if (down) throw const LyricsSearchException('could not be reached.');
      return [_result()];
    });
    await batch.start([_song(1, 'Bells')]);
    expect(statuses(), [Failed]);

    down = false;
    await batch.retryFailed();
    expect(statuses(), [Saved]);
  });

  test('pauses after the song it is on, and carries on from there', () async {
    late final BatchController batch;
    batch = batchWith((_) async {
      if (state().count<Saved>() == 0) batch.pause();
      return [_result()];
    });
    await batch.start([_song(1, 'Bells'), _song(2, 'Bells')]);
    expect(statuses(), [Saved, Waiting]);

    await batch.resume();
    expect(statuses(), [Saved, Saved]);
  });
}
