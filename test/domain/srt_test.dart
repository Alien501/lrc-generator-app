import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lyric_line.dart';
import 'package:lrc_generator/domain/formats/srt_builder.dart';

void main() {
  test('line mode: each line lasts until the next, the last one is capped', () {
    final lines = [
      LyricLine.untimed('One').withTime(1),
      LyricLine.untimed('').withTime(3.5),
      LyricLine.untimed('Two').withTime(65.043),
      LyricLine.untimed('Unstamped'),
    ];

    expect(
      buildSrt(lines, SyncMode.line),
      '1\n00:00:01,000 --> 00:00:03,500\nOne\n\n'
      '2\n00:01:05,043 --> 00:01:13,043\nTwo\n',
    );
  });

  test('word mode: a line ends when its last word ends', () {
    const lines = [
      LyricLine(text: 'Hi there', words: [Word('Hi', time: 1, end: 1.5), Word('there', time: 1.5, end: 2)]),
      LyricLine(text: 'Next', words: [Word('Next', time: 4, end: 5)]),
    ];

    expect(buildSrt(lines, SyncMode.word), startsWith('1\n00:00:01,000 --> 00:00:02,000\nHi there\n'));
  });
}
