enum SyncMode { line, word }

/// Times are in seconds. `time` is when the word starts, `end` when it stops.
/// A word that [joinsNext] runs straight into the next one, like syllables: `fan|ta|sy`.
class Word {
  const Word(this.text, {this.time, this.end, this.joinsNext = false, this.background = false});

  final String text;
  final double? time;
  final double? end;
  final bool joinsNext;
  final bool background;

  Word stamped({required double? time, required double? end}) =>
      Word(text, time: time, end: end, joinsNext: joinsNext, background: background);

  Word joined() => copyWith(joinsNext: true);

  /// For everything but clearing a time, which [stamped] does.
  Word copyWith({String? text, double? time, double? end, bool? joinsNext}) => Word(
    text ?? this.text,
    time: time ?? this.time,
    end: end ?? this.end,
    joinsNext: joinsNext ?? this.joinsNext,
    background: background,
  );

  Word withBackground(bool background) =>
      Word(text, time: time, end: end, joinsNext: joinsNext, background: background);
}

class LyricLine {
  const LyricLine({required this.text, this.time, required this.words, this.singer});

  factory LyricLine.untimed(String text) => LyricLine(text: text, words: wordsOf(text));

  /// A line built from timed words; its text is the words written out.
  factory LyricLine.fromWords(List<Word> words, {double? time, String? singer}) =>
      LyricLine(text: textOf(words), time: time, words: words, singer: singer);

  final String text;
  final double? time;
  final List<Word> words;

  /// Id of the [Singer] this line belongs to, if tagged.
  final String? singer;

  bool get isBlank => text.isEmpty;

  /// Whether every part that needs a time has one.
  bool isSynced(SyncMode mode) =>
      mode == SyncMode.line ? time != null : words.isNotEmpty && words.every((w) => w.time != null);

  bool get isBackground => words.isNotEmpty && words.every((w) => w.background);

  double? get firstWordTime {
    for (final word in words) {
      if (word.time != null) return word.time;
    }
    return null;
  }

  double? get lastWordEnd => words.isEmpty ? null : words.last.end;

  LyricLine withTime(double? time) => LyricLine(text: text, time: time, words: words, singer: singer);

  LyricLine withWords(List<Word> words) => LyricLine(text: text, time: time, words: words, singer: singer);

  LyricLine withSinger(String? singer) => LyricLine(text: text, time: time, words: words, singer: singer);

  LyricLine withBackground(bool background) => withWords([for (final w in words) w.withBackground(background)]);

  /// Indexes of [words] grouped into whole words: syllables that join stay together.
  static List<List<int>> groupsOf(List<Word> words) {
    final groups = <List<int>>[];
    for (var i = 0; i < words.length; i++) {
      if (i == 0 || !words[i - 1].joinsNext) groups.add([]);
      groups.last.add(i);
    }
    return groups;
  }

  static List<Word> wordsOf(String text) => text.split(' ').map(Word.new).toList();

  static String textOf(List<Word> words) => [
    for (var i = 0; i < words.length; i++)
      words[i].joinsNext || i == words.length - 1 ? words[i].text : '${words[i].text} ',
  ].join();
}

/// Character range a word covers in the line's text. The word-by-word tracker slides over these.
class WordSpan {
  const WordSpan(this.start, this.end);

  final int start;
  final int end;

  static List<WordSpan> of(List<Word> words) {
    final spans = <WordSpan>[];
    var offset = 0;
    for (final word in words) {
      spans.add(WordSpan(offset, offset + word.text.length));
      offset += word.text.length + (word.joinsNext ? 0 : 1);
    }
    return spans;
  }

  /// Length of the whole line in tracker units.
  static int lengthOf(List<Word> words) => words.isEmpty ? 0 : of(words).last.end;
}
