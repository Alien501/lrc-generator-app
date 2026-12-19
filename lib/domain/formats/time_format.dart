/// `mm:ss.mmm`, the timestamp format written into LRC files.
String formatLrcTime(double seconds) {
  final totalMs = (seconds * 1000).round();
  final min = totalMs ~/ 60000;
  final sec = (totalMs ~/ 1000) % 60;
  final ms = totalMs % 1000;
  return '${_pad(min)}:${_pad(sec)}.${_pad(ms, 3)}';
}

/// `1:05`, for showing playback position.
String formatClock(double seconds) {
  final whole = seconds.isFinite ? seconds.floor() : 0;
  return '${whole ~/ 60}:${_pad(whole % 60)}';
}

String _pad(int n, [int width = 2]) => n.toString().padLeft(width, '0');

/// `1:05.043`, the clock form TTML lyrics use.
String formatTtmlTime(double seconds) {
  final totalMs = (seconds * 1000).round();
  return '${totalMs ~/ 60000}:${_pad((totalMs ~/ 1000) % 60)}.${_pad(totalMs % 1000, 3)}';
}

/// Reads TTML time expressions: `65.043`, `1:05.043`, `0:01:05.043` or `65.043s`.
double? parseTtmlTime(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final text = value.trim();
  if (text.endsWith('s')) return double.tryParse(text.substring(0, text.length - 1));
  var seconds = 0.0;
  for (final part in text.split(':')) {
    final n = double.tryParse(part);
    if (n == null) return null;
    seconds = seconds * 60 + n;
  }
  return seconds;
}
