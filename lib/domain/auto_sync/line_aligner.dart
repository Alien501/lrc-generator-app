import 'dart:math' as math;
import 'dart:typed_data';

/// A word the speech model heard, with when it was sung.
class HeardWord {
  const HeardWord(this.text, this.start, this.end);

  final String text;
  final double start;
  final double end;
}

/// When each line starts, from matching the known lyrics to what the speech model heard.
class LineTimes {
  const LineTimes(this.times, this.heard);

  /// Seconds, one per line; null for blank lines.
  final List<double?> times;

  /// Lines timed from words actually heard. The rest are placed between them.
  final Set<int> heard;

  /// How much of the song was heard, 0 to 1. Below about half, the times are mostly guesses.
  double get confidence {
    final sung = times.where((t) => t != null).length;
    return sung == 0 ? 0 : heard.length / sung;
  }
}

/// The speech model reports words about this late; measured on 20 English songs.
const speechLateness = 0.7;

/// A sung word takes about this long, to walk back from a later word to its line's start.
const _wordTime = 0.15;

/// Lines after the last heard one are placed this far apart.
const _lineGap = 3.0;

const _minSimilarity = 0.7;

LineTimes alignLines(List<String> lines, List<HeardWord> words) {
  final heard = [...words]..sort((a, b) => a.start.compareTo(b.start));
  final tokens = <String>[];
  final owner = <int>[];
  final firstToken = <int, int>{};
  for (var line = 0; line < lines.length; line++) {
    for (final word in lines[line].split(RegExp(r'\s+'))) {
      final token = normalizeWord(word);
      if (token.isEmpty) continue;
      firstToken.putIfAbsent(line, () => tokens.length);
      tokens.add(token);
      owner.add(line);
    }
  }
  final heardTokens = [for (final w in heard) normalizeWord(w.text)];

  // Each matched word says where its line would start; a line trusts two such words, or one long exact one.
  final guesses = <int, List<double>>{};
  final strong = <int>{};
  for (final MapEntry(key: k, value: j) in _matchInOrder(tokens, heardTokens).entries) {
    final line = owner[k];
    guesses.putIfAbsent(line, () => []).add(heard[j].start - (k - firstToken[line]!) * _wordTime);
    if (tokens[k] == heardTokens[j] && tokens[k].length >= 4) strong.add(line);
  }
  final anchors = {
    for (final MapEntry(key: line, value: starts) in guesses.entries)
      if (starts.length >= 2 || strong.contains(line)) line: _median(starts) - speechLateness,
  };
  final kept = _inOrder(anchors);

  // Lines nobody heard are spread evenly between heard ones, counting sung lines only: blank lines are breaks.
  final sung = [
    for (var line = 0; line < lines.length; line++)
      if (firstToken.containsKey(line)) line,
  ];
  final known = [
    for (final (position, line) in sung.indexed)
      if (kept.containsKey(line)) position,
  ];
  double at(int position) => kept[sung[position]]!;
  final times = List<double?>.filled(lines.length, null);
  for (final (position, line) in sung.indexed) {
    final before = known.where((k) => k <= position).lastOrNull;
    final after = known.where((k) => k > position).firstOrNull;
    final time = switch ((before, after)) {
      (final b?, _) when b == position => at(b),
      (final b?, final a?) => at(b) + (at(a) - at(b)) * (position - b) / (a - b),
      (final b?, null) => at(b) + (position - b) * _lineGap,
      (null, final a?) => at(a) - (a - position) * _lineGap,
      _ => 0.0,
    };
    times[line] = (math.max(0.0, time) * 100).roundToDouble() / 100;
  }
  return LineTimes(times, kept.keys.toSet());
}

/// Lower case letters and digits only, so "Don't," and "dont" compare equal. Keeps combining marks for scripts like Tamil.
String normalizeWord(String word) => word.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}\p{M}]', unicode: true), '');

/// 1 for the same word, down to 0; tolerant of a wrong letter or two, the speech model's usual mistake.
double similarity(String a, String b) {
  if (a == b) return 1;
  if (a.length < 2 || b.length < 2) return 0;
  return 2 * _commonLength(a, b) / (a.length + b.length);
}

int _commonLength(String a, String b) {
  var previous = List<int>.filled(b.length + 1, 0);
  for (var i = 0; i < a.length; i++) {
    final current = List<int>.filled(b.length + 1, 0);
    for (var j = 0; j < b.length; j++) {
      current[j + 1] = a.codeUnitAt(i) == b.codeUnitAt(j) ? previous[j] + 1 : math.max(previous[j + 1], current[j]);
    }
    previous = current;
  }
  return previous[b.length];
}

/// Pairs lyric words with heard words without crossing (Needleman–Wunsch), maximising the summed similarity.
Map<int, int> _matchInOrder(List<String> lyric, List<String> heard) {
  final n = lyric.length, m = heard.length;
  final similar = [
    for (final word in lyric) Float32List.fromList([for (final h in heard) similarity(word, h)]),
  ];
  final score = List.generate(n + 1, (_) => Float64List(m + 1));
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      var best = math.max(score[i - 1][j], score[i][j - 1]);
      final s = similar[i - 1][j - 1];
      if (s >= _minSimilarity) best = math.max(best, score[i - 1][j - 1] + s);
      score[i][j] = best;
    }
  }
  final pairs = <int, int>{};
  var i = n, j = m;
  while (i > 0 && j > 0) {
    final s = similar[i - 1][j - 1];
    if (s >= _minSimilarity && (score[i][j] - (score[i - 1][j - 1] + s)).abs() < 1e-6) {
      pairs[--i] = --j;
    } else if (score[i - 1][j] >= score[i][j - 1]) {
      i--;
    } else {
      j--;
    }
  }
  return pairs;
}

/// The longest run of anchors whose times grow with the line order. The rest matched a chorus sung at another time.
Map<int, double> _inOrder(Map<int, double> anchors) {
  final items = anchors.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  if (items.isEmpty) return {};
  final length = List<int>.filled(items.length, 1);
  final previous = List<int>.filled(items.length, -1);
  for (var i = 0; i < items.length; i++) {
    for (var j = 0; j < i; j++) {
      if (items[j].value < items[i].value && length[j] + 1 > length[i]) {
        length[i] = length[j] + 1;
        previous[i] = j;
      }
    }
  }
  var i = List.generate(items.length, (k) => k).reduce((a, b) => length[b] > length[a] ? b : a);
  final kept = <int, double>{};
  for (; i != -1; i = previous[i]) {
    kept[items[i].key] = items[i].value;
  }
  return kept;
}

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}
