import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/auto_sync/line_aligner.dart';

/// Words as the model reports them: [late] seconds after they were really sung.
List<HeardWord> sung(List<(double, String)> words, {double late = 0.7}) => [
  for (final (time, line) in words)
    for (final (i, word) in line.split(' ').indexed)
      HeardWord(word, time + late + i * 0.15, time + late + i * 0.15 + 0.1),
];

void main() {
  const lyrics = [
    'Lanterns on the harbour',
    'Quiet as the tide',
    '',
    'Evening bells across the water',
    'Carry every window home',
  ];

  test('lines the model heard start where they were sung, less its lateness', () {
    final result = alignLines(lyrics, sung([(4, lyrics[0]), (7.2, lyrics[1]), (12, lyrics[3]), (16, lyrics[4])]));

    expect(result.times, [4.0, 7.2, null, 12.0, 16.0]);
    expect(result.confidence, 1);
  });

  test('a line nobody heard is placed between its neighbours', () {
    final result = alignLines(lyrics, sung([(4, lyrics[0]), (12, lyrics[3]), (16, lyrics[4])]));

    expect(result.heard, {0, 3, 4});
    expect(result.times[1], closeTo(8, 0.01));
    expect(result.confidence, 0.75);
  });

  test("a misheard letter still matches; one short word alone doesn't time a line", () {
    final result = alignLines(
      ['Evening bells across the water', 'on'],
      [const HeardWord('evenin', 12.7, 13), const HeardWord('bels', 12.85, 13.2), const HeardWord('on', 20.7, 20.8)],
    );

    expect(result.times.first, 12.0);
    expect(result.heard, {0});
  });

  test('a chorus sung once is matched to the repeat it was sung at', () {
    const song = ['Every road is one we know', 'Lanterns on the harbour', 'Every road is one we know'];

    final result = alignLines(song, sung([(10, song[1]), (30, song[2])]));

    expect(result.heard, {1, 2});
    expect(result.times, [7.0, 10.0, 30.0]);
  });

  test('nothing heard gives nothing to trust', () {
    final result = alignLines(lyrics, const []);
    expect(result.confidence, 0);
    expect(result.heard, isEmpty);
  });

  test('words compare without case, punctuation or apostrophes, in any script', () {
    expect(normalizeWord("Don't,"), 'dont');
    expect(normalizeWord('வானிலே'), 'வானிலே');
    expect(similarity('harbour', 'harbor'), greaterThan(0.7));
    expect(similarity('tide', 'home'), lessThan(0.7));
  });
}
