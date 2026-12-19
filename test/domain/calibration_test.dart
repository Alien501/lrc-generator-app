import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/calibration/click_track.dart';
import 'package:lrc_generator/domain/calibration/tap_calibration.dart';
import 'package:lrc_generator/domain/entities/app_settings.dart';

void main() {
  const track = ClickTrack();
  final beats = track.clickTimes.skip(track.countIn).toList();

  test('steady late taps measure as that delay', () {
    final result = measureTaps(track, [for (final b in beats) b + 0.18])!;

    expect(result.offsetMs, 180);
    expect(result.spreadMs, 0);
    expect(result.isReliable, isTrue);
  });

  test('a stray tap does not move the median', () {
    final taps = [for (final b in beats) b + 0.15, beats[3] + 0.29];

    expect(measureTaps(track, taps)!.offsetMs, 150);
  });

  test('count-in taps and too few taps give no result', () {
    final countIn = [for (final c in track.clickTimes.take(track.countIn)) c + 0.1];

    expect(measureTaps(track, [...countIn, beats[0] + 0.1]), isNull);
  });

  test('uneven taps are flagged as unreliable', () {
    final taps = [for (final (i, b) in beats.indexed) b + (i.isEven ? 0.0 : 0.25)];

    expect(measureTaps(track, taps)!.isReliable, isFalse);
  });

  test('the click track is a valid WAV of the right length', () {
    final wav = track.wav(sampleRate: 8000);
    final header = ByteData.sublistView(wav, 0, 44);

    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    expect(header.getUint32(40, Endian.little), wav.length - 44);
    expect((wav.length - 44) / 2 / 8000, closeTo(track.duration, 0.01));
  });

  test('the offset moves stamps earlier, never below zero', () {
    const settings = AppSettings(reactionOffsetMs: 200);

    expect(settings.stampTime(10), closeTo(9.8, 1e-9));
    expect(settings.stampTime(0.1), 0);
  });
}
