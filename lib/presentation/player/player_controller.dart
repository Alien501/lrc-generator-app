import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/song.dart';
import '../../domain/repositories/audio_player.dart';
import '../providers.dart';

/// Times are in seconds, like the lyrics.
class PlayerState {
  const PlayerState({this.playing = false, this.position = 0, this.duration = 0, this.speed = 1});

  final bool playing;
  final double position;
  final double duration;
  final double speed;

  double get progress => duration > 0 ? (position / duration).clamp(0, 1) : 0;

  PlayerState copyWith({bool? playing, double? position, double? duration, double? speed}) => PlayerState(
    playing: playing ?? this.playing,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    speed: speed ?? this.speed,
  );
}

final playerProvider = NotifierProvider<PlayerController, PlayerState>(PlayerController.new);

class PlayerController extends Notifier<PlayerState> {
  late AudioPlayer _player;
  Timer? _part;

  @override
  PlayerState build() {
    _player = ref.watch(audioPlayerProvider);
    final subscriptions = [
      _player.positions.listen((p) => state = state.copyWith(position: _seconds(p))),
      _player.playing.listen((playing) => state = state.copyWith(playing: playing)),
      _player.completed.listen((_) async {
        await _player.pause();
        await _player.seek(Duration.zero);
      }),
    ];
    ref.onDispose(() {
      _part?.cancel();
      for (final s in subscriptions) {
        s.cancel();
      }
    });
    return const PlayerState();
  }

  /// Read straight from the player so sync stamps are exact, not one frame behind.
  double get currentTime => _seconds(_player.position);

  Future<void> open(Song song) async {
    _part?.cancel();
    await _player.pause();
    final duration = await _player.open(song.path) ?? song.duration;
    await _player.setSpeed(1);
    state = PlayerState(duration: _seconds(duration));
  }

  void toggle() {
    _part?.cancel();
    state.playing ? _player.pause() : _player.play();
  }

  void pause() {
    _part?.cancel();
    _player.pause();
  }

  /// Plays from [start] and stops at [end], to hear one word. The player's own position is
  /// watched rather than a clock, so it is right at any speed.
  void playPart(double start, double end) {
    seek(start);
    _player.play();
    _part = Timer.periodic(const Duration(milliseconds: 15), (_) {
      if (currentTime >= end) pause();
    });
  }

  void seek(double seconds) {
    _part?.cancel();
    final clamped = seconds.clamp(0, state.duration > 0 ? state.duration : seconds).toDouble();
    _player.seek(Duration(microseconds: (clamped * 1e6).round()));
    state = state.copyWith(position: clamped);
  }

  void skip(double seconds) => seek(currentTime + seconds);

  void setSpeed(double speed) {
    _player.setSpeed(speed);
    state = state.copyWith(speed: speed);
  }

  static double _seconds(Duration d) => d.inMicroseconds / 1e6;
}
