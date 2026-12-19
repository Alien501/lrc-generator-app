import 'dart:math';
import 'dart:typed_data';

/// A metronome to tap along with: [countIn] accented clicks to find the beat, then the ones that count.
class ClickTrack {
  const ClickTrack({this.interval = 0.6, this.countIn = 4, this.clicks = 16, this.leadIn = 1.0});

  final double interval;
  final int countIn;
  final int clicks;
  final double leadIn;

  List<double> get clickTimes => [for (var i = 0; i < clicks; i++) leadIn + i * interval];

  double get duration => leadIn + clicks * interval + 0.5;

  /// 16-bit mono PCM WAV: a short decaying tone per click, higher for the count-in.
  Uint8List wav({int sampleRate = 44100}) {
    final samples = Int16List((duration * sampleRate).ceil());
    final length = (0.035 * sampleRate).round();
    for (final (i, start) in clickTimes.indexed) {
      final pitch = i < countIn ? 1500.0 : 1000.0;
      final first = (start * sampleRate).round();
      for (var n = 0; n < length && first + n < samples.length; n++) {
        final t = n / sampleRate;
        samples[first + n] = (sin(2 * pi * pitch * t) * exp(-t * 90) * 30000).round();
      }
    }

    final data = samples.buffer.asUint8List();
    final header = ByteData(44)
      ..setUint32(0, 0x52494646) // RIFF
      ..setUint32(4, 36 + data.length, Endian.little)
      ..setUint32(8, 0x57415645) // WAVE
      ..setUint32(12, 0x666d7420) // fmt
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, sampleRate, Endian.little)
      ..setUint32(28, sampleRate * 2, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little)
      ..setUint32(36, 0x64617461) // data
      ..setUint32(40, data.length, Endian.little);
    return Uint8List.fromList([...header.buffer.asUint8List(), ...data]);
  }
}
