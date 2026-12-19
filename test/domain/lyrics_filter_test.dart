import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lyrics_filter.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';

void main() {
  const lrc = StoredLyrics(text: '[00:01.00]a', source: LyricsSource.lrcFile, timing: LyricsTiming.synced);
  const tags = StoredLyrics(text: 'a', source: LyricsSource.tags, timing: LyricsTiming.plain);
  const none = StoredLyrics.missing;

  Iterable<LyricsFilter> matching(StoredLyrics s) => LyricsFilter.values.where((f) => f.matches(s));

  test('each kind of stored lyrics matches the right filters', () {
    expect(matching(lrc), [LyricsFilter.all, LyricsFilter.hasLyrics, LyricsFilter.lyricsFile]);
    expect(matching(tags), [LyricsFilter.all, LyricsFilter.hasLyrics, LyricsFilter.embedded]);
    expect(matching(none), [LyricsFilter.all, LyricsFilter.none]);
  });
}
