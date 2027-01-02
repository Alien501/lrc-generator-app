import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/auto_sync/line_aligner.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';
import 'package:lrc_generator/domain/entities/song.dart';
import 'package:lrc_generator/domain/repositories/draft_store.dart';
import 'package:lrc_generator/domain/repositories/speech_model_store.dart';
import 'package:lrc_generator/domain/repositories/speech_recognizer.dart';
import 'package:lrc_generator/domain/speech/speech_catalog.dart';
import 'package:lrc_generator/domain/speech/speech_model.dart';
import 'package:lrc_generator/domain/sync/sync_session.dart';
import 'package:lrc_generator/presentation/providers.dart';
import 'package:lrc_generator/presentation/sync/auto_sync/auto_sync_controller.dart';
import 'package:lrc_generator/presentation/sync/sync_controller.dart';

const _song = Song(
  id: 1,
  title: 'Evening Bells',
  artist: '',
  album: '',
  path: '/music/bells.mp3',
  duration: Duration.zero,
);
const _lyrics = 'Lanterns on the harbour\nQuiet as the tide\nEvening bells across the water\nCarry every window home';

class _Drafts implements DraftStore {
  @override
  Future<SyncSession?> load(Song song) async => null;
  @override
  Future<void> save(Song song, SyncSession session) async {}
  @override
  Future<void> delete(Song song) async {}
  @override
  Future<Set<String>> identities() async => {};
}

class _Models implements SpeechModelStore {
  @override
  Future<String?> pathOf(SpeechModel model) async => '/models/${model.installedName}';
  @override
  Future<Map<String, int>> installed() async => {};
  @override
  Stream<double> download(SpeechModel model) => const Stream.empty();
  @override
  Future<void> delete(SpeechModel model) async {}
}

class _Recognizer implements SpeechRecognizer {
  final events = StreamController<Listening>();
  String? heardLanguage, heardHint;
  var cancelled = false;

  @override
  Stream<Listening> listen({
    required String songPath,
    required String modelPath,
    required String voiceDetectionPath,
    required String language,
    String hint = '',
  }) {
    heardLanguage = language;
    heardHint = hint;
    events.onCancel = () => cancelled = true;
    return events.stream;
  }
}

/// The model hears these lines, each sung at the given second, reported 0.7 s late as it does.
List<HeardWord> _heard(Map<String, double> lines) => [
  for (final MapEntry(key: line, value: at) in lines.entries)
    for (final (i, word) in line.split(' ').indexed) HeardWord(word, at + 0.7 + i * 0.15, at + 0.8 + i * 0.15),
];

void main() {
  late _Recognizer recognizer;
  late ProviderContainer container;
  final english = installedLanguages({englishModel.file}).first;

  setUp(() async {
    recognizer = _Recognizer();
    container = ProviderContainer(
      overrides: [
        draftStoreProvider.overrideWithValue(_Drafts()),
        speechModelStoreProvider.overrideWithValue(_Models()),
        speechRecognizerProvider.overrideWithValue(recognizer),
      ],
    );
    addTearDown(container.dispose);
    await container
        .read(syncProvider.notifier)
        .open(_song, const StoredLyrics(text: _lyrics, source: LyricsSource.lrcFile, timing: LyricsTiming.plain));
    container.listen(autoSyncProvider, (_, _) {});
  });

  Future<AutoSync> settle() async {
    for (var i = 0; i < 100 && container.read(autoSyncProvider) is AutoSyncListening; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    return container.read(autoSyncProvider);
  }

  test('listens in the chosen language, with the lyrics as a hint, and shows progress', () async {
    await container.read(autoSyncProvider.notifier).start(english);
    recognizer.events.add(const ListeningProgress(0.4));
    await pumpEventQueue();

    expect(recognizer.heardLanguage, 'en');
    expect(recognizer.heardHint, _lyrics);
    expect((container.read(autoSyncProvider) as AutoSyncListening).progress, 0.4);
  });

  test('times every line from what it heard, as one step undo takes back', () async {
    await container.read(autoSyncProvider.notifier).start(english);
    recognizer.events.add(
      ListeningDone(
        _heard({
          'Lanterns on the harbour': 4,
          'Quiet as the tide': 7.2,
          'Evening bells across the water': 12,
          'Carry every window home': 16,
        }),
      ),
    );

    final done = await settle() as AutoSyncDone;
    expect((done.heard, done.lines), (4, 4));
    final sung = container.read(syncProvider).lines.where((l) => !l.isBlank);
    expect([for (final l in sung) l.time], [4.0, 7.2, 12.0, 16.0]);
    expect(container.read(syncProvider).activeLine, 0);

    container.read(syncProvider.notifier).undo();
    expect(container.read(syncProvider).lines.every((l) => l.time == null), isTrue);
  });

  test('hearing too little changes nothing', () async {
    await container.read(autoSyncProvider.notifier).start(english);
    recognizer.events.add(ListeningDone(_heard({'Quiet as the tide': 7.2})));

    final result = await settle() as AutoSyncHeardTooLittle;
    expect(result.result.confidence, 0.25);
    expect(container.read(syncProvider).lines.every((l) => l.time == null), isTrue);

    container.read(autoSyncProvider.notifier).useAnyway();
    expect(container.read(autoSyncProvider), isA<AutoSyncDone>());
    expect(container.read(syncProvider).lines.where((l) => l.time != null), isNotEmpty);
  });

  test('word by word, every word gets a time', () async {
    container.read(syncProvider.notifier).setMode(SyncMode.word);
    await container.read(autoSyncProvider.notifier).start(english);
    recognizer.events.add(
      ListeningDone(
        _heard({
          'Lanterns on the harbour': 4,
          'Quiet as the tide': 7.2,
          'Evening bells across the water': 12,
          'Carry every window home': 16,
        }),
      ),
    );

    expect(await settle(), isA<AutoSyncDone>());
    final first = container.read(syncProvider).lines.first;
    expect([for (final w in first.words) w.time], [4.0, 4.15, 4.3, 4.45]);
    expect(first.time, 4.0);
  });

  test('with no lyrics yet it writes them, timed, as one step undo takes back', () async {
    container.read(syncProvider.notifier).clear();
    await container.read(autoSyncProvider.notifier).start(english);
    expect(recognizer.heardHint, isEmpty);
    recognizer.events.add(ListeningDone(_heard({'Lanterns on the harbour': 4, 'Quiet as the tide': 7.2})));

    expect(await settle(), isA<AutoSyncWrote>());
    final lines = container.read(syncProvider).lines;
    expect([for (final l in lines) l.text], ['Lanterns on the harbour', 'Quiet as the tide']);
    expect([for (final l in lines) l.time], [closeTo(4, 0.01), closeTo(7.2, 0.01)]);

    container.read(syncProvider.notifier).undo();
    expect(container.read(syncProvider).hasText, isFalse);
  });

  test('a song it cannot read ends in a message, not a crash', () async {
    await container.read(autoSyncProvider.notifier).start(english);
    recognizer.events.addError(StateError('unsupported codec'));

    expect(await settle(), isA<AutoSyncFailed>());
  });

  test('cancelling stops listening and goes back to the start', () async {
    await container.read(autoSyncProvider.notifier).start(english);
    container.read(autoSyncProvider.notifier).cancel();
    await pumpEventQueue();

    expect(recognizer.cancelled, isTrue);
    expect(container.read(autoSyncProvider), isA<AutoSyncReady>());
  });
}
