import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/auto_sync/line_aligner.dart';
import '../../../domain/auto_sync/lyrics_draft.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/repositories/speech_recognizer.dart';
import '../../../domain/speech/speech_catalog.dart';
import '../../providers.dart';
import '../sync_controller.dart';

sealed class AutoSync {
  const AutoSync();
}

final class AutoSyncReady extends AutoSync {
  const AutoSyncReady();
}

final class AutoSyncListening extends AutoSync {
  const AutoSyncListening(this.progress);

  final double progress;
}

final class AutoSyncDone extends AutoSync {
  const AutoSyncDone({required this.heard, required this.lines});

  /// Lines timed from words it heard; the others were placed between them.
  final int heard;
  final int lines;
}

/// There were no lyrics, so it wrote them from what it heard.
final class AutoSyncWrote extends AutoSync {
  const AutoSyncWrote(this.lines);

  final int lines;
}

/// It heard too little of the song for the times to be worth more than guesses, so nothing was changed unless asked.
final class AutoSyncHeardTooLittle extends AutoSync {
  const AutoSyncHeardTooLittle(this.result);

  final LineTimes result;
}

final class AutoSyncFailed extends AutoSync {
  const AutoSyncFailed(this.message);

  final String message;
}

final autoSyncProvider = NotifierProvider.autoDispose<AutoSyncController, AutoSync>(AutoSyncController.new);

/// Listens to the song being synced and times its lines from what it hears, or, with no lyrics yet, writes them.
class AutoSyncController extends Notifier<AutoSync> {
  /// Below this share of lines heard, most times would be guesses: measured on 20 English songs, the rest lands within
  /// 2 seconds for about 8 lines in 10 above it, and far fewer below.
  static const enoughHeard = 0.5;

  StreamSubscription<Listening>? _listening;

  @override
  AutoSync build() {
    ref.onDispose(() => _listening?.cancel());
    return const AutoSyncReady();
  }

  Future<void> start(SpeechLanguage language) async {
    final song = ref.read(syncProvider.notifier).song;
    final session = ref.read(syncProvider);
    final lines = [
      for (final line in session.lines) [for (final word in line.words) word.text],
    ];
    final store = ref.read(speechModelStoreProvider);
    final model = await store.pathOf(language.model);
    final voiceDetection = await store.pathOf(speechModels.firstWhere((m) => m.voiceDetection));
    if (!ref.mounted) return;
    if (song == null || model == null || voiceDetection == null) {
      state = const AutoSyncFailed('Download the language in Settings → Auto-sync first.');
      return;
    }

    state = const AutoSyncListening(0);
    _listening = ref
        .read(speechRecognizerProvider)
        .listen(
          songPath: song.path,
          modelPath: model,
          voiceDetectionPath: voiceDetection,
          language: language.code,
          hint: session.text,
        )
        .listen(
          (event) => switch (event) {
            ListeningProgress(:final value) => state = AutoSyncListening(value),
            ListeningDone(:final words) => session.hasText ? _time(lines, words) : _write(words),
          },
          onError: (Object error) {
            debugPrint('Auto-sync could not listen: $error');
            if (ref.mounted) state = const AutoSyncFailed("Couldn't listen to this song. Sync it by hand instead.");
          },
        );
  }

  void cancel() {
    _listening?.cancel();
    _listening = null;
    state = const AutoSyncReady();
  }

  Future<void> _time(List<List<String>> lines, List<HeardWord> words) async {
    final result = await Isolate.run(_aligning(lines, words));
    if (!ref.mounted) return;
    if (result.confidence < enoughHeard) {
      state = AutoSyncHeardTooLittle(result);
      return;
    }
    _use(result);
  }

  void _write(List<HeardWord> words) {
    final lines = draftLyrics(words);
    if (lines.isEmpty) {
      state = const AutoSyncFailed("It didn't hear any singing it could write down. Fetch the lyrics or type them.");
      return;
    }
    ref.read(syncProvider.notifier).useDraft(lines);
    state = AutoSyncWrote(lines.length);
  }

  /// Keeps the times it found though it heard too little: the heard lines are often right, and fixing the rest can
  /// still beat tapping every line.
  void useAnyway() {
    if (state case AutoSyncHeardTooLittle(:final result)) _use(result);
  }

  /// Word times when syncing word by word, line times otherwise.
  void _use(LineTimes result) {
    final sync = ref.read(syncProvider.notifier);
    if (ref.read(syncProvider).mode == SyncMode.word) {
      sync.useWordTimes(result.words);
    } else {
      sync.useLineTimes(result.times);
    }
    state = AutoSyncDone(heard: result.heard.length, lines: result.times.where((t) => t != null).length);
  }
}

/// [alignLines] as a task for another isolate, made out here so the closure carries nothing the controller holds.
LineTimes Function() _aligning(List<List<String>> lines, List<HeardWord> words) =>
    () => alignLines(lines, words);
