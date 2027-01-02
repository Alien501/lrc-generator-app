import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/auto_sync/line_aligner.dart';

/// Words as the model reports them: [late] seconds after they were really sung.
List<HeardWord> sung(List<(double, String)> words, {double late = 0.7}) => [
  for (final (time, line) in words)
    for (final (i, word) in line.split(' ').indexed)
      HeardWord(word, time + late + i * 0.15, time + late + i * 0.15 + 0.1),
];

/// The lyrics split into words, as a line's words are.
List<List<String>> words(List<String> lines) => [for (final line in lines) line.isEmpty ? <String>[] : line.split(' ')];

void main() {
  const lyrics = [
    'Lanterns on the harbour',
    'Quiet as the tide',
    '',
    'Evening bells across the water',
    'Carry every window home',
  ];

  test('lines the model heard start where they were sung, less its lateness', () {
    final result = alignLines(
      words(lyrics),
      sung([(4, lyrics[0]), (7.2, lyrics[1]), (12, lyrics[3]), (16, lyrics[4])]),
    );

    expect(result.times, [4.0, 7.2, null, 12.0, 16.0]);
    expect(result.confidence, 1);
  });

  test('a line nobody heard is placed between its neighbours', () {
    final result = alignLines(words(lyrics), sung([(4, lyrics[0]), (12, lyrics[3]), (16, lyrics[4])]));

    expect(result.heard, {0, 3, 4});
    expect(result.times[1], closeTo(8, 0.01));
    expect(result.confidence, 0.75);
  });

  test("a misheard letter still matches; one short word alone doesn't time a line", () {
    final result = alignLines(words(['Evening bells across the water', 'on']), [
      const HeardWord('evenin', 12.7, 13),
      const HeardWord('bels', 12.85, 13.2),
      const HeardWord('on', 20.7, 20.8),
    ]);

    expect(result.times.first, 12.0);
    expect(result.heard, {0});
  });

  test('a chorus sung once is matched to the repeat it was sung at', () {
    const song = ['Every road is one we know', 'Lanterns on the harbour', 'Every road is one we know'];

    final result = alignLines(words(song), sung([(10, song[1]), (30, song[2])]));

    expect(result.heard, {1, 2});
    expect(result.times, [7.0, 10.0, 30.0]);
  });

  test('words it heard start where they were sung; the others fill the gaps by length', () {
    final heardWords = sung([(4, lyrics[0]), (7.2, lyrics[1]), (12, lyrics[3]), (16, lyrics[4])])
      ..removeWhere((w) => w.text == 'the' || w.text == 'across');
    final result = alignLines(words(lyrics), heardWords);

    final first = result.words[0]!;
    expect([for (final w in first) w.$1], [4.0, 4.15, 4.27, 4.45]);
    expect(first.first.$2, first[1].$1, reason: 'a word lasts until the next one');
    expect(result.words[2], isNull);
    expect(result.words[3]!.first.$1, 12.0);
    final last = result.words[4]!;
    expect(last.last.$2, lessThanOrEqualTo(16 + 4 * 0.6), reason: 'the last line does not stretch to the end');
  });

  test('nothing heard gives nothing to trust', () {
    final result = alignLines(words(lyrics), const []);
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
