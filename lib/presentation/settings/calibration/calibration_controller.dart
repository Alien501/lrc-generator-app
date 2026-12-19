import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/calibration/click_track.dart';
import '../../../domain/calibration/tap_calibration.dart';
import '../../providers.dart';

enum CalibrationPhase { ready, tapping, done }

class CalibrationState {
  const CalibrationState({this.phase = CalibrationPhase.ready, this.position = 0, this.taps = 0, this.result});

  final CalibrationPhase phase;
  final double position;
  final int taps;

  /// Null when done with too few usable taps.
  final CalibrationResult? result;
}

final calibrationProvider = NotifierProvider.autoDispose<CalibrationController, CalibrationState>(
  CalibrationController.new,
);

/// Plays a click track through a player and records where on the player's clock each tap lands,
/// exactly as sync stamps are taken, so the measured delay is the one stamps would have.
class CalibrationController extends Notifier<CalibrationState> {
  static const track = ClickTrack();

  final _taps = <double>[];
  StreamSubscription<Duration>? _ticks;

  @override
  CalibrationState build() {
    ref.onDispose(() => _ticks?.cancel());
    return const CalibrationState();
  }

  Future<void> start() async {
    final player = ref.read(calibrationPlayerProvider);
    _taps.clear();
    await _ticks?.cancel();
    await player.openBytes(track.wav(), contentType: 'audio/wav');
    state = const CalibrationState(phase: CalibrationPhase.tapping);
    _ticks = player.positions.listen((p) {
      final seconds = p.inMicroseconds / 1e6;
      if (seconds >= track.duration - 0.3) {
        _finish();
      } else {
        state = CalibrationState(phase: CalibrationPhase.tapping, position: seconds, taps: _taps.length);
      }
    });
    await player.play();
  }

  void tap() {
    if (state.phase != CalibrationPhase.tapping) return;
    _taps.add(ref.read(calibrationPlayerProvider).position.inMicroseconds / 1e6);
    state = CalibrationState(phase: CalibrationPhase.tapping, position: state.position, taps: _taps.length);
  }

  void _finish() {
    _ticks?.cancel();
    ref.read(calibrationPlayerProvider).pause();
    state = CalibrationState(phase: CalibrationPhase.done, taps: _taps.length, result: measureTaps(track, _taps));
  }
}
