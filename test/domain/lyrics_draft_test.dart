import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/auto_sync/line_aligner.dart';
import 'package:lrc_generator/domain/auto_sync/lyrics_draft.dart';

/// Words sung one after another, [gap] seconds of silence after each, starting at [from].
List<HeardWord> sung(String text, {required double from, double gap = 0.05}) {
  final words = <HeardWord>[];
  var at = from;
  for (final word in text.split(' ')) {
    words.add(HeardWord(word, at, at + 0.3));
    at += 0.3 + gap;
  }
  return words;
}

void main() {
  test('a pause starts a new line, timed from its first word', () {
    final lines = draftLyrics([
      ...sung('I walked along the road', from: 10),
      ...sung('thinking of you', from: 13),
    ]);

    expect(lines.map((l) => l.text), ['I walked along the road', 'thinking of you']);
    expect(lines.first.time, closeTo(10 - speechLateness, 1e-9));
    expect(lines.last.time, closeTo(13 - speechLateness, 1e-9));
  });

  test('a long run of singing still breaks into lines', () {
    final run = sung(List.generate(30, (i) => 'w$i').join(' '), from: 5, gap: 0.02);
    final lines = draftLyrics(run);

    expect(lines.length, greaterThan(2));
    expect(lines.every((l) => l.words.length <= 12), isTrue);
    expect(lines.expand((l) => l.words).length, 30, reason: 'no word is lost');
  });

  test('words come in any order, and nothing heard writes nothing', () {
    final words = sung('one two three', from: 0.2);
    expect(draftLyrics(words.reversed.toList()).single.text, 'one two three');
    expect(draftLyrics(words).single.time, 0, reason: 'never before the song starts');
    expect(draftLyrics(const []), isEmpty);
  });
}
