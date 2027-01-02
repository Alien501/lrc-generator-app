import '../entities/lyric_line.dart';
import '../entities/lyrics_credit.dart';
import '../entities/singer.dart';
import '../formats/parsed_lyrics.dart';
import 'word_editing.dart';

enum LineEdit { insertBelow, duplicate, remove }

/// Everything about syncing one song's lyrics. Immutable: every action returns a new session.
///
/// Line mode: `activeLine` starts at -1 ("before the first line") and each [next] stamps a line.
/// Word mode: a tracker slides through the active line's characters, stamping words it passes.
class SyncSession {
  const SyncSession({
    this.lines = const [],
    this.mode = SyncMode.line,
    this.loadedSynced = false,
    this.activeLine = -1,
    this.tracker = 0,
    this.editingLine,
    this.singers = Singer.defaults,
    this.credit,
  });

  factory SyncSession.fromText(String content, {LyricsCredit? credit}) {
    final parsed = parseLyrics(content);
    return SyncSession(
      lines: parsed.lines,
      mode: parsed.mode,
      loadedSynced: parsed.isSynced,
      activeLine: _startLine(parsed.mode),
      singers: parsed.singers,
      credit: credit,
    );
  }

  final List<LyricLine> lines;
  final SyncMode mode;
  final bool loadedSynced;
  final int activeLine;
  final double tracker;
  final int? editingLine;
  final List<Singer> singers;

  /// Set when the lyrics were fetched online; shown next to them as the provider asks.
  final LyricsCredit? credit;

  String get text {
    final body = lines.isNotEmpty && lines.last.isBlank ? lines.sublist(0, lines.length - 1) : lines;
    return body.map((l) => l.text).join('\n');
  }

  bool get hasText => text.trim().isNotEmpty;

  LyricLine? get current => _lineAt(activeLine);

  SyncSession withPlainText(String text) =>
      _copy(lines: parsePlain(text), loadedSynced: false, activeLine: _startLine(mode), tracker: 0);

  /// Switching modes starts over at the top; staying in the same mode keeps the place (for resumed drafts).
  /// Word mode starts at the first line with words; blank ones have nothing to sync.
  SyncSession withMode(SyncMode mode) {
    if (mode == this.mode) return this;
    if (mode == SyncMode.line) return _copy(mode: mode, activeLine: -1, tracker: 0);
    final first = lines.indexWhere((l) => !l.isBlank);
    return _copy(mode: mode).goToLine(first < 0 ? 0 : first);
  }

  // Line by line

  SyncSession next(double time) {
    if (activeLine >= lines.length - 1) return this;
    final target = activeLine + 1;
    return _copy(lines: _replace(target, lines[target].withTime(time)), activeLine: target, editingLine: null);
  }

  SyncSession previous() {
    if (activeLine < 0) return this;
    return _copy(lines: _replace(activeLine, lines[activeLine].withTime(null)), activeLine: activeLine - 1);
  }

  SyncSession nudge(int index, double delta) {
    final line = lines[index];
    if (line.time == null) return this;
    return _copy(lines: _replace(index, line.withTime(line.time! + delta)), activeLine: index);
  }

  SyncSession focus(int index) => _copy(activeLine: index);

  SyncSession startEditing(int? index) => _copy(editingLine: index);

  /// [from] is the line's words before typing began, so timing is not lost half way through an edit.
  SyncSession rename(int index, String text, {List<Word>? from}) {
    final line = lines[index];
    final words = rewriteWords(from ?? line.words, text);
    return _copy(
      lines: _replace(index, LyricLine(text: text, time: line.time, words: words, singer: line.singer)),
    );
  }

  /// Index of the last line that has started by [position], or -1.
  int lineAt(double position) {
    var index = -1;
    for (var i = 0; i < lines.length; i++) {
      final start = lines[i].time ?? (mode == SyncMode.word ? lines[i].firstWordTime : null);
      if (start == null) continue;
      if (start > position) break;
      index = i;
    }
    return index;
  }

  // Word by word

  /// Moves the tracker to [position]: words it enters get a start, words it leaves get an end.
  /// Moving back clears stamps past the tracker, so a part can simply be slid again.
  SyncSession track(double position, double time) {
    final line = current;
    if (line == null) return this;
    final spans = WordSpan.of(line.words);
    final words = <Word>[];
    for (var i = 0; i < line.words.length; i++) {
      final word = line.words[i];
      final entered = position > spans[i].start;
      final left = entered && position >= spans[i].end;
      words.add(word.stamped(time: entered ? (word.time ?? time) : null, end: left ? (word.end ?? time) : null));
    }
    return _copy(lines: _replace(activeLine, line.withWords(words)), tracker: position);
  }

  /// When the tracker is released: moves on once the whole line has been slid through.
  SyncSession finishTrack() {
    final words = current?.words ?? const [];
    return words.isEmpty || words.last.end == null ? this : _advance();
  }

  /// On to the next line that has words. Stays on the last one.
  SyncSession _advance() {
    final next = lines.indexWhere((l) => !l.isBlank, activeLine + 1);
    return next < 0 ? this : goToLine(next);
  }

  /// The next line after this one that still needs timing, or null.
  int? get nextUnsynced {
    final next = lines.indexWhere((l) => !l.isBlank && !l.isSynced(mode), activeLine + 1);
    return next < 0 ? null : next;
  }

  SyncSession resetCurrentWords() {
    final line = current;
    if (line == null || line.words.every((w) => w.time == null && w.end == null)) return this;
    final cleared = [for (final w in line.words) w.stamped(time: null, end: null)];
    return _copy(lines: _replace(activeLine, line.withWords(cleared)), tracker: 0);
  }

  // Word by word, holding a button: press when a word starts, release when it ends.

  /// The word the next press will stamp, or null once the line is done.
  int? get nextHeldWord {
    final words = current?.words ?? const [];
    for (var i = 0; i < words.length; i++) {
      if (words[i].end == null) return i;
    }
    return null;
  }

  SyncSession holdStart(double time) {
    final index = nextHeldWord;
    final line = current;
    if (index == null || line == null) return this;
    final span = WordSpan.of(line.words)[index];
    return _copy(
      lines: _replace(
        activeLine,
        line.withWords(_with(line.words, index, line.words[index].stamped(time: time, end: null))),
      ),
      tracker: span.start + (span.end - span.start) / 2,
    );
  }

  /// Ends the held word; after the line's last word, moves to the next line.
  SyncSession holdEnd(double time) {
    final index = nextHeldWord;
    final line = current;
    if (index == null || line == null) return this;
    final word = line.words[index];
    if (word.time == null) return this;
    final ended = word.stamped(time: word.time, end: time > word.time! ? time : word.time! + 0.05);
    final updated = _copy(
      lines: _replace(activeLine, line.withWords(_with(line.words, index, ended))),
      tracker: WordSpan.of(line.words)[index].end.toDouble(),
    );
    final lastWord = index == line.words.length - 1;
    return lastWord ? updated._advance() : updated;
  }

  // One word at a time: its timing, and its syllables

  SyncSession nudgeWordStart(int index, double delta) => _editWords((words) => nudgeStart(words, index, delta));

  SyncSession nudgeWordEnd(int index, double delta) => _editWords((words) => nudgeEnd(words, index, delta));

  /// Cuts a word into syllables after its first [at] letters.
  SyncSession split(int index, int at) => _editWords((words) => splitWord(words, index, at));

  /// Joins a syllable with the one after it.
  SyncSession join(int index) => _editWords((words) => joinWord(words, index));

  SyncSession _editWords(List<Word> Function(List<Word> words) edit) {
    final line = current;
    if (line == null) return this;
    final words = edit(line.words);
    if (identical(words, line.words)) return this;
    // The line starts with its first word, wherever that moves to.
    final edited = line.withWords(words).withTime(line.time == null ? null : words.first.time ?? line.time);
    return _copy(lines: _replace(activeLine, edited), tracker: trackerFor(edited));
  }

  static List<Word> _with(List<Word> words, int index, Word word) => [
    for (var i = 0; i < words.length; i++) i == index ? word : words[i],
  ];

  SyncSession goToLine(int index) {
    if (lines.isEmpty) return this;
    final target = index.clamp(0, lines.length - 1);
    return _copy(activeLine: target, tracker: trackerFor(lines[target]));
  }

  /// Puts auto-sync's times on the lines (null leaves a line as it is), from the first line so the user can check them.
  SyncSession withLineTimes(List<double?> times) => _copy(
    lines: [
      for (final (i, line) in lines.indexed)
        if (i < times.length && times[i] != null)
          LyricLine(text: line.text, time: times[i], singer: line.singer, words: line.words)
        else
          line,
    ],
    activeLine: lines.isEmpty ? -1 : 0,
  );

  /// Auto-sync's times for every word: (start, end) per word of each line, null keeps a line as it is. A line starts
  /// with its first word. Back at the first line, to check it from the top.
  SyncSession withWordTimes(List<List<(double, double)>?> times) => _copy(
    lines: [
      for (final (i, line) in lines.indexed)
        switch (i < times.length ? times[i] : null) {
          final words? when words.length == line.words.length && words.isNotEmpty =>
            line
                .withWords([
                  for (final (w, word) in line.words.indexed) word.stamped(time: words[w].$1, end: words[w].$2),
                ])
                .withTime(words.first.$1),
          _ => line,
        },
    ],
    activeLine: 0,
    tracker: 0,
  );

  /// Moves every stamp by [delta] seconds, for lyrics that are all a little early or late.
  SyncSession shiftAll(double delta) {
    double? move(double? t) => t == null ? null : ((t + delta) * 1000).roundToDouble().clamp(0, double.infinity) / 1000;
    return _copy(
      lines: [
        for (final line in lines)
          LyricLine(
            text: line.text,
            time: move(line.time),
            singer: line.singer,
            words: [for (final w in line.words) w.stamped(time: move(w.time), end: move(w.end))],
          ),
      ],
    );
  }

  // Singers and background vocals

  SyncSession tagSinger(int index, String? singer) => _copy(lines: _replace(index, lines[index].withSinger(singer)));

  SyncSession toggleBackground(int index) =>
      _copy(lines: _replace(index, lines[index].withBackground(!lines[index].isBackground)));

  SyncSession renameSinger(String id, String name) =>
      _copy(singers: [for (final s in singers) s.id == id ? s.renamed(name) : s]);

  // Shared line tools: insert below the active line, or duplicate or remove it

  SyncSession editLine(LineEdit edit, {String text = ''}) {
    final body = lines.isNotEmpty && lines.last.isBlank ? lines.sublist(0, lines.length - 1) : [...lines];
    final anchor = activeLine < 0 ? -1 : activeLine;
    switch (edit) {
      case LineEdit.insertBelow:
        body.insert(anchor + 1, LyricLine.untimed(text));
      case LineEdit.duplicate:
        if (anchor < 0 || anchor >= body.length) return this;
        body.insert(anchor + 1, LyricLine.untimed(body[anchor].text).withSinger(body[anchor].singer));
      case LineEdit.remove:
        if (anchor < 0 || anchor >= body.length) return this;
        body.removeAt(anchor);
    }
    final all = [...body, LyricLine.untimed('')];
    // Removing the last line leaves the one before it active.
    final active = edit == LineEdit.remove && activeLine >= body.length ? body.length - 1 : activeLine;
    if (mode == SyncMode.line) return _copy(lines: all, activeLine: active);
    return _copy(lines: all).goToLine(active);
  }

  LyricLine? _lineAt(int index) => index >= 0 && index < lines.length ? lines[index] : null;

  List<LyricLine> _replace(int index, LyricLine line) => [
    for (var i = 0; i < lines.length; i++) i == index ? line : lines[i],
  ];

  static int _startLine(SyncMode mode) => mode == SyncMode.line ? -1 : 0;

  static const _keep = Object();

  SyncSession _copy({
    List<LyricLine>? lines,
    SyncMode? mode,
    bool? loadedSynced,
    int? activeLine,
    double? tracker,
    Object? editingLine = _keep,
    List<Singer>? singers,
  }) => SyncSession(
    lines: lines ?? this.lines,
    mode: mode ?? this.mode,
    loadedSynced: loadedSynced ?? this.loadedSynced,
    activeLine: activeLine ?? this.activeLine,
    tracker: tracker ?? this.tracker,
    editingLine: identical(editingLine, _keep) ? this.editingLine : editingLine as int?,
    singers: singers ?? this.singers,
    credit: credit,
  );
}
