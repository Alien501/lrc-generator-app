import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/speech/speech_catalog.dart';
import '../../../domain/speech/speech_model.dart';
import '../../providers.dart';

class SpeechModelsState {
  const SpeechModelsState({this.installed = const {}, this.downloading = const {}, this.failed = const {}});

  /// Size on disk by [SpeechModel.file].
  final Map<String, int> installed;

  /// Progress from 0 to 1 by [SpeechModel.file].
  final Map<String, double> downloading;

  /// Why a download failed, by [SpeechModel.file].
  final Map<String, String> failed;

  int get usedBytes => installed.values.fold(0, (sum, size) => sum + size);

  SpeechModelsState copyWith({
    Map<String, int>? installed,
    Map<String, double>? downloading,
    Map<String, String>? failed,
  }) => SpeechModelsState(
    installed: installed ?? this.installed,
    downloading: downloading ?? this.downloading,
    failed: failed ?? this.failed,
  );
}

final speechModelsProvider = NotifierProvider<SpeechModelsController, SpeechModelsState>(SpeechModelsController.new);

/// What auto-sync has downloaded, and downloads in flight. Kept alive so a download goes on when its screen closes.
class SpeechModelsController extends Notifier<SpeechModelsState> {
  final _running = <String, StreamSubscription<double>>{};

  @override
  SpeechModelsState build() {
    ref.onDispose(() {
      for (final download in _running.values) {
        download.cancel();
      }
    });
    Future.microtask(_refresh);
    return const SpeechModelsState();
  }

  Future<void> _refresh() async {
    final installed = await ref.read(speechModelStoreProvider).installed();
    if (ref.mounted) state = state.copyWith(installed: installed);
  }

  /// A language pack is no use without voice detection, so that comes along with the first one.
  void download(SpeechModel model) {
    final detector = speechModels.firstWhere((m) => m.voiceDetection);
    if (!model.voiceDetection && !state.installed.containsKey(detector.file)) _start(detector);
    _start(model);
  }

  void _start(SpeechModel model) {
    if (_running.containsKey(model.file)) return;
    state = state.copyWith(
      downloading: {...state.downloading, model.file: 0},
      failed: {...state.failed}..remove(model.file),
    );
    _running[model.file] = ref
        .read(speechModelStoreProvider)
        .download(model)
        .listen(
          (progress) => state = state.copyWith(downloading: {...state.downloading, model.file: progress}),
          onError: (Object error) {
            _finish(model);
            state = state.copyWith(failed: {...state.failed, model.file: _messageOf(error)});
          },
          onDone: () {
            _finish(model);
            _refresh();
          },
        );
  }

  void cancel(SpeechModel model) {
    _running[model.file]?.cancel();
    _finish(model);
  }

  Future<void> delete(SpeechModel model) async {
    await ref.read(speechModelStoreProvider).delete(model);
    await _refresh();
  }

  void _finish(SpeechModel model) {
    _running.remove(model.file);
    state = state.copyWith(downloading: {...state.downloading}..remove(model.file));
  }

  String _messageOf(Object error) =>
      error.toString().contains('damaged') ? 'The download was damaged. Try again.' : 'The download failed. Try again.';
}
