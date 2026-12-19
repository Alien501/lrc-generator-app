import 'click_track.dart';

class CalibrationResult {
  const CalibrationResult({required this.offsetMs, required this.spreadMs, required this.taps});

  /// How late taps land, on average (median). Positive means late.
  final int offsetMs;

  /// How much taps wander around that; small means a trustworthy result.
  final int spreadMs;

  /// Taps that matched a beat after the count-in.
  final int taps;

  static const minimumTaps = 6;

  bool get isReliable => taps >= minimumTaps && spreadMs <= 60;
}

/// Matches each tap to the nearest beat after the count-in and takes the median delay,
/// so a stray or missed tap does not skew the result.
CalibrationResult? measureTaps(ClickTrack track, List<double> tapTimes) {
  final beats = track.clickTimes.skip(track.countIn).toList();
  final delays = <double>[];
  for (final tap in tapTimes) {
    final beat = beats.reduce((a, b) => (tap - a).abs() <= (tap - b).abs() ? a : b);
    final delay = tap - beat;
    if (delay.abs() < track.interval / 2) delays.add(delay);
  }
  if (delays.length < CalibrationResult.minimumTaps) return null;

  final offset = _median(delays);
  final spread = _median([for (final d in delays) (d - offset).abs()]);
  return CalibrationResult(offsetMs: (offset * 1000).round(), spreadMs: (spread * 1000).round(), taps: delays.length);
}

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
}
