import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/calibration/click_track.dart';
import '../../../domain/calibration/tap_calibration.dart';
import '../../../domain/repositories/audio_player.dart';
import '../../providers.dart';

enum CalibrationPhase { ready, tapping, done }

class CalibrationState {
  const CalibrationState({
    this.phase = CalibrationPhase.ready,
    this.position = 0,
    this.taps = 0,
    this.result,
    this.error,
  });

  final CalibrationPhase phase;
  final double position;
  final int taps;

  /// Null when done with too few usable taps.
  final CalibrationResult? result;

  /// Why the click track could not be played, if it could not.
  final String? error;
}

final calibrationProvider = NotifierProvider.autoDispose<CalibrationController, CalibrationState>(
  CalibrationController.new,
);

/// Plays a click track through a player and records where on the player's clock each tap lands,
/// exactly as sync stamps are taken, so the measured delay is the one stamps would have.
class CalibrationController extends Notifier<CalibrationState> {
  static const track = ClickTrack();

  /// Watched, not read: the player must live as long as the calibration screen, or it is disposed mid-test.
  late AudioPlayer _player;
  final _taps = <double>[];
  StreamSubscription<Duration>? _ticks;

  @override
  CalibrationState build() {
    _player = ref.watch(calibrationPlayerProvider);
    ref.onDispose(() {
      _ticks?.cancel();
      _player.pause();
    });
    return const CalibrationState();
  }

  Future<void> start() async {
    _taps.clear();
    await _ticks?.cancel();
    try {
      await _player.openBytes(track.wav(), contentType: 'audio/wav');
    } on Object catch (e) {
      state = CalibrationState(error: 'The click track could not be played ($e).');
      return;
    }
    if (!ref.mounted) return;
    state = const CalibrationState(phase: CalibrationPhase.tapping);
    _ticks = _player.positions.listen((p) {
      final seconds = p.inMicroseconds / 1e6;
      if (seconds >= track.duration - 0.3) {
        _finish();
      } else {
        state = CalibrationState(phase: CalibrationPhase.tapping, position: seconds, taps: _taps.length);
      }
    });
    await _player.play();
  }

  void tap() {
    if (state.phase != CalibrationPhase.tapping) return;
    _taps.add(_player.position.inMicroseconds / 1e6);
    state = CalibrationState(phase: CalibrationPhase.tapping, position: state.position, taps: _taps.length);
  }

  void _finish() {
    _ticks?.cancel();
    _player.pause();
    state = CalibrationState(phase: CalibrationPhase.done, taps: _taps.length, result: measureTaps(track, _taps));
  }
}
