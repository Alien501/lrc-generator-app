import 'dart:math';

import 'package:characters/characters.dart';

import '../entities/lyric_line.dart';

/// Changes to a line's words, one word at a time. Each returns [words] itself when nothing changes.

/// The shortest a word can be made.
const _minLength = 0.02;

/// Letters as people see them: a Tamil vowel sign or an accent stays with the letter it belongs to.
List<String> lettersOf(String text) => text.characters.toList();

/// Cuts a word into two syllables after its first [at] letters, sharing its time out by length.
List<Word> splitWord(List<Word> words, int index, int at) {
  final word = words[index];
  final letters = lettersOf(word.text);
  if (at <= 0 || at >= letters.length) return words;

  final (time, end) = (word.time, word.end);
  final cut = time != null && end != null ? _round(time + (end - time) * at / letters.length) : null;
  return [
    ...words.take(index),
    word.stamped(time: time, end: cut).copyWith(text: letters.take(at).join(), joinsNext: true),
    word.stamped(time: cut, end: end).copyWith(text: letters.skip(at).join()),
    ...words.skip(index + 1),
  ];
}

/// Joins a syllable with the one after it.
List<Word> joinWord(List<Word> words, int index) {
  final word = words[index];
  if (!word.joinsNext || index + 1 >= words.length) return words;
  final next = words[index + 1];
  return [
    ...words.take(index),
    word.stamped(time: word.time, end: next.end).copyWith(text: word.text + next.text, joinsNext: next.joinsNext),
    ...words.skip(index + 2),
  ];
}

/// Moves the start of a timed word. Words that touch keep touching, and none can pass another.
List<Word> nudgeStart(List<Word> words, int index, double delta) {
  final word = words[index];
  final start = word.time;
  if (start == null) return words;
  final previous = index > 0 ? words[index - 1] : null;
  final low = previous?.time == null ? 0.0 : previous!.time! + _minLength;
  final high = word.end == null ? double.infinity : word.end! - _minLength;
  final time = _between(start + delta, low, high);

  final patched = [...words]..[index] = word.copyWith(time: time);
  final previousEnd = previous?.end;
  if (previousEnd != null && (previousEnd == start || previousEnd > time)) {
    patched[index - 1] = previous!.copyWith(end: time);
  }
  return patched;
}

/// Moves the end of a timed word, by the same rules as [nudgeStart].
List<Word> nudgeEnd(List<Word> words, int index, double delta) {
  final word = words[index];
  final oldEnd = word.end;
  if (oldEnd == null) return words;
  final next = index + 1 < words.length ? words[index + 1] : null;
  final high = next?.end == null ? double.infinity : next!.end! - _minLength;
  final end = _between(oldEnd + delta, (word.time ?? 0) + _minLength, high);

  final patched = [...words]..[index] = word.copyWith(end: end);
  final nextStart = next?.time;
  if (nextStart != null && (nextStart == oldEnd || nextStart < end)) {
    patched[index + 1] = next!.copyWith(time: end);
  }
  return patched;
}

/// New text for a line. Words before and after the edit keep their timing and syllables, and when
/// the number of words is the same, a corrected word keeps its timing too.
List<Word> rewriteWords(List<Word> words, String text) {
  final before = [
    for (final group in LyricLine.groupsOf(words)) [for (final i in group) words[i]],
  ];
  final after = text.split(' ');
  final shorter = min(before.length, after.length);

  var head = 0;
  while (head < shorter && LyricLine.textOf(before[head]) == after[head]) {
    head++;
  }
  var tail = 0;
  while (tail < shorter - head &&
      LyricLine.textOf(before[before.length - 1 - tail]) == after[after.length - 1 - tail]) {
    tail++;
  }

  final background = words.isNotEmpty && words.first.background;
  return [
    for (var i = 0; i < after.length; i++)
      if (i < head)
        ...before[i]
      else if (i >= after.length - tail)
        ...before[before.length - (after.length - i)]
      else if (before.length == after.length)
        Word(after[i], time: before[i].first.time, end: before[i].last.end, background: background)
      else
        Word(after[i], background: background),
  ];
}

/// Where the slide tracker belongs on a line: after its last finished word.
double trackerFor(LyricLine line) {
  final done = line.words.lastIndexWhere((w) => w.end != null);
  return done < 0 ? 0 : WordSpan.of(line.words)[done].end.toDouble();
}

double _between(double n, double low, double high) => _round(max(low, min(n, high)));

double _round(double n) => (n * 1000).round() / 1000;
