import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/video/lyric_video.dart';

void main() {
  final lines = [
    LyricLine.untimed('one').withTime(10),
    LyricLine.untimed(''),
    LyricLine.untimed('not timed'),
    LyricLine.untimed('two').withTime(20),
  ];

  test('a video shows the sung lines that have a time', () {
    expect(videoLines(lines).map((l) => l.text), ['one', 'two']);
  });

  test('a part starts just before its first line and lasts the length chosen, inside the song', () {
    final shown = videoLines(lines);
    expect(videoPart(shown, 0, VideoLength.s30, 200), (start: 9.4, end: 39.4));
    expect(videoPart(shown, 1, VideoLength.s60, 50), (start: 19.4, end: 50.0));
    expect(videoPart(shown, 0, VideoLength.whole, 200), (start: 0.0, end: 200.0));
  });
}
