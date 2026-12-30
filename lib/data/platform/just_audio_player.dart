import 'dart:io';
import 'dart:typed_data';

import 'package:just_audio/just_audio.dart' as ja;
import 'package:path_provider/path_provider.dart';

import '../../domain/repositories/audio_player.dart';

class JustAudioPlayer implements AudioPlayer {
  final _player = ja.AudioPlayer();

  @override
  Future<Duration?> open(String path) => _player.setFilePath(path);

  @override
  Future<Duration?> openBytes(Uint8List bytes, {required String contentType}) async {
    final extension = contentType.split('/').last;
    final file = File('${(await getTemporaryDirectory()).path}/generated-${bytes.length}.$extension');
    await file.writeAsBytes(bytes);
    return _player.setFilePath(file.path);
  }

  @override
  Future<void> play() async {
    // just_audio's play() completes only when playback stops, so it is not awaited.
    _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Duration get position => _player.position;

  @override
  Stream<Duration> get positions => _player.createPositionStream(
    steps: 1000000,
    minPeriod: const Duration(milliseconds: 16),
    maxPeriod: const Duration(milliseconds: 16),
  );

  @override
  Stream<bool> get playing => _player.playingStream;

  @override
  Stream<void> get completed => _player.processingStateStream.where((state) => state == ja.ProcessingState.completed);

  @override
  Future<void> dispose() => _player.dispose();
}
