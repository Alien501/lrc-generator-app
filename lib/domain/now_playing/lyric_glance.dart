import '../entities/lyric_line.dart';

/// The line being sung at [seconds], or -1 before the first one. Blank lines count, so an instrumental break shows.
int playingLine(List<LyricLine> lines, double seconds) {
  var playing = -1;
  for (var i = 0; i < lines.length; i++) {
    final start = lines[i].time ?? lines[i].firstWordTime;
    if (start == null) continue;
    if (start > seconds) break;
    playing = i;
  }
  return playing;
}

/// What the lock screen and the widget show for one moment of a song.
class LyricGlance {
  const LyricGlance({required this.title, required this.artist, required this.line, required this.next});

  factory LyricGlance.at(List<LyricLine> lines, int index, {required String title, required String artist}) {
    String textOf(int i) => i >= 0 && i < lines.length ? lines[i].text : '';
    final next = lines.skip(index + 1).where((l) => !l.isBlank).firstOrNull?.text ?? '';
    return LyricGlance(title: title, artist: artist, line: index < 0 ? '' : textOf(index), next: next);
  }

  final String title;
  final String artist;
  final String line;
  final String next;

  @override
  bool operator ==(Object other) =>
      other is LyricGlance &&
      other.title == title &&
      other.artist == artist &&
      other.line == line &&
      other.next == next;

  @override
  int get hashCode => Object.hash(title, artist, line, next);
}
