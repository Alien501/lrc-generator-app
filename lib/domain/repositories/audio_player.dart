import 'dart:typed_data';

abstract interface class AudioPlayer {
  Future<Duration?> open(String path);

  /// Plays audio held in memory, such as a generated WAV.
  Future<Duration?> openBytes(Uint8List bytes, {required String contentType});

  Future<void> play();

  Future<void> pause();

  Future<void> seek(Duration position);

  Future<void> setSpeed(double speed);

  /// The exact position right now, read from the player rather than the last emitted value.
  Duration get position;

  Stream<Duration> get positions;

  Stream<bool> get playing;

  /// Emits when playback reaches the end of the song.
  Stream<void> get completed;

  Future<void> dispose();
}
