import 'dart:async';

import 'package:flutter/services.dart';

/// Dart side of `android/.../MediaBridge.kt`.
class MediaChannel {
  static const _channel = MethodChannel('lrc_generator/media');

  Future<int> sdkInt() async => await _channel.invokeMethod<int>('sdkInt') ?? 0;

  Future<void> keepScreenOn(bool on) => _channel.invokeMethod<void>('keepScreenOn', {'on': on});

  Future<List<Map<String, Object?>>> querySongs() async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>('querySongs') ?? const [];
    return [for (final row in rows) row.cast<String, Object?>()];
  }

  Future<List<int>> lyricsFileStamps(List<String> paths) async =>
      await _channel.invokeListMethod<int>('lyricsFileStamps', {'paths': paths}) ?? const [];

  Future<List<Map<String, String>>> lyricsStatuses(List<String> paths) async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>('lyricsStatuses', {'paths': paths}) ?? const [];
    return [for (final row in rows) row.cast<String, String>()];
  }

  Future<String?> readLyricsTag(String path) => _channel.invokeMethod<String>('readLyricsTag', {'path': path});

  Future<void> writeLyricsTag(String path, String lyrics) =>
      _channel.invokeMethod<void>('writeLyricsTag', {'path': path, 'lyrics': lyrics});

  /// Writes the song as 16 kHz mono float samples to [out], for speech recognition. Returns the sample count and the
  /// loudest sample.
  Future<({int samples, double peak})> decodeForSpeech(String path, String out) async {
    final result = await _channel.invokeMapMethod<String, Object?>('decodeForSpeech', {'path': path, 'out': out});
    return (samples: result!['samples']! as int, peak: (result['peak']! as num).toDouble());
  }

  Future<Uint8List?> artwork({required int id, required String path, required int size}) =>
      _channel.invokeMethod<Uint8List>('artwork', {'id': id, 'path': path, 'size': size});

  /// Audio handed over by other apps: first whatever launched the app, then each one after.
  /// Each event has `path`, `name` and `isCopy`.
  Stream<Map<String, Object?>> sharedAudio() {
    final events = StreamController<Map<String, Object?>>();
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'audioShared') events.add((call.arguments as Map).cast<String, Object?>());
    });
    _channel.invokeMapMethod<String, Object?>('listenForSharedAudio').then((first) {
      if (first != null) events.add(first);
    });
    return events.stream;
  }
}
