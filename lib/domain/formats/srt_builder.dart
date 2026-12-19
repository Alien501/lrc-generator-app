import '../entities/lyric_line.dart';

/// Subtitles for lyric videos. Each line shows until the next timed line starts
/// (in word mode, until its last word ends), and never longer than [_maxCue].
String buildSrt(List<LyricLine> lines, SyncMode mode) {
  final timed = <({String text, double start, double? end})>[
    for (final line in lines)
      if (_startOf(line, mode) case final double start)
        (text: line.text, start: start, end: mode == SyncMode.word ? line.words.lastOrNull?.end : null),
  ]..sort((a, b) => a.start.compareTo(b.start));

  final cues = <String>[];
  for (var i = 0; i < timed.length; i++) {
    final cue = timed[i];
    if (cue.text.trim().isEmpty) continue;
    final next = i + 1 < timed.length ? timed[i + 1].start : null;
    var end = cue.end ?? next ?? cue.start + _maxCue;
    if (next != null && end > next) end = next;
    if (end - cue.start > _maxCue) end = cue.start + _maxCue;
    cues.add('${cues.length + 1}\n${_srtTime(cue.start)} --> ${_srtTime(end)}\n${cue.text}\n');
  }
  return cues.join('\n');
}

const _maxCue = 8.0;

double? _startOf(LyricLine line, SyncMode mode) => mode == SyncMode.word ? line.firstWordTime ?? line.time : line.time;

/// `00:01:05,043`
String _srtTime(double seconds) {
  final ms = (seconds * 1000).round();
  String pad(int n, [int width = 2]) => n.toString().padLeft(width, '0');
  return '${pad(ms ~/ 3600000)}:${pad(ms ~/ 60000 % 60)}:${pad(ms ~/ 1000 % 60)},${pad(ms % 1000, 3)}';
}
