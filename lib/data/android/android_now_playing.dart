import 'dart:async';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/entities/now_playing.dart';
import '../../domain/now_playing/lyric_glance.dart';
import '../../domain/repositories/now_playing_source.dart';

/// Dart side of `android/.../nowplaying/NowPlayingBridge.kt`.
class AndroidNowPlaying implements NowPlayingSource, LyricGlances {
  AndroidNowPlaying() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openNowPlaying' && await _takeOpenRequest()) _openRequests.add(null);
    });
  }

  static const _channel = MethodChannel('lrc_generator/now_playing');
  static const _changes = EventChannel('lrc_generator/now_playing/changes');

  final _openRequests = StreamController<void>.broadcast();

  @override
  late final Stream<NowPlaying?> changes = _changes.receiveBroadcastStream().map(
    (event) => event == null ? null : _read((event as Map).cast<String, Object?>()),
  );

  @override
  Stream<void> get openRequests async* {
    if (await _takeOpenRequest()) yield null;
    yield* _openRequests.stream;
  }

  Future<bool> _takeOpenRequest() async => await _channel.invokeMethod<bool>('takeOpenRequest') ?? false;

  @override
  Future<bool> isAllowed() async => await _channel.invokeMethod<bool>('isAllowed') ?? false;

  @override
  Future<void> openAccessSettings() => _channel.invokeMethod<void>('openAccessSettings');

  @override
  Future<void> play() => _channel.invokeMethod<void>('play');

  @override
  Future<void> pause() => _channel.invokeMethod<void>('pause');

  @override
  Future<void> seek(Duration position) => _channel.invokeMethod<void>('seek', {'ms': position.inMilliseconds});

  @override
  Future<bool> requestPermission() async => (await Permission.notification.request()).isGranted;

  @override
  Future<void> show(LyricGlance glance) => _channel.invokeMethod<void>('showGlance', {
    'title': glance.title,
    'artist': glance.artist,
    'line': glance.line,
    'next': glance.next,
  });

  @override
  Future<void> hide() => _channel.invokeMethod<void>('hideGlance');

  NowPlaying _read(Map<String, Object?> e) => NowPlaying(
    track: PlayingTrack(
      app: e['app'] as String? ?? '',
      title: e['title'] as String? ?? '',
      artist: e['artist'] as String? ?? '',
      album: e['album'] as String? ?? '',
      duration: Duration(milliseconds: (e['durationMs'] as num?)?.toInt() ?? 0),
      artwork: e['artwork'] as Uint8List?,
    ),
    clock: PlaybackClock(
      position: Duration(milliseconds: (e['positionMs'] as num?)?.toInt() ?? 0),
      sampledAt: DateTime.fromMillisecondsSinceEpoch((e['sampledAtMs'] as num?)?.toInt() ?? 0),
      speed: (e['speed'] as num?)?.toDouble() ?? 1,
      playing: e['playing'] as bool? ?? false,
    ),
  );
}
