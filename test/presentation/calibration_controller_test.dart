import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/repositories/audio_player.dart';
import 'package:lrc_generator/presentation/providers.dart';
import 'package:lrc_generator/presentation/settings/calibration/calibration_controller.dart';

class _Player implements AudioPlayer {
  final ticks = StreamController<Duration>.broadcast();
  Duration now = Duration.zero;
  var opened = 0;
  var played = 0;
  var disposed = false;
  Object? failOpen;

  @override
  Future<Duration?> openBytes(Uint8List bytes, {required String contentType}) async {
    if (failOpen case final error?) throw error;
    opened++;
    return null;
  }

  @override
  Future<void> play() async => played++;
  @override
  Duration get position => now;
  @override
  Stream<Duration> get positions => ticks.stream;
  @override
  Future<void> dispose() async => disposed = true;
  @override
  Future<Duration?> open(String path) async => null;
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Stream<bool> get playing => const Stream.empty();
  @override
  Stream<void> get completed => const Stream.empty();
}

void main() {
  late List<_Player> created;
  late ProviderContainer container;

  setUp(() {
    created = [];
    container = ProviderContainer(
      overrides: [
        calibrationPlayerProvider.overrideWith((ref) {
          final player = _Player();
          created.add(player);
          ref.onDispose(player.dispose);
          return player;
        }),
      ],
    );
    addTearDown(container.dispose);
  });

  test('start plays the click track on one player that stays alive, and taps read its clock', () async {
    final sub = container.listen(calibrationProvider, (_, _) {});
    addTearDown(sub.close);
    final calibration = container.read(calibrationProvider.notifier);

    await calibration.start();
    final player = created.single;
    expect(player.opened, 1);
    expect(player.played, 1);
    expect(player.disposed, isFalse);

    const track = CalibrationController.track;
    for (final beat in track.clickTimes.skip(track.countIn)) {
      player.now = Duration(microseconds: ((beat + 0.18) * 1e6).round());
      calibration.tap();
    }
    player.ticks.add(Duration(microseconds: (track.duration * 1e6).round()));
    await Future<void>.delayed(Duration.zero);

    final state = container.read(calibrationProvider);
    expect(created, hasLength(1));
    expect(state.phase, CalibrationPhase.done);
    expect(state.result!.offsetMs, 180);
  });

  test('a click track that cannot be played says so instead of failing silently', () async {
    final sub = container.listen(calibrationProvider, (_, _) {});
    addTearDown(sub.close);
    container.read(calibrationProvider);
    created.single.failOpen = Exception('no audio output');

    await container.read(calibrationProvider.notifier).start();

    final state = container.read(calibrationProvider);
    expect(state.phase, CalibrationPhase.ready);
    expect(state.error, contains('no audio output'));
  });
}
