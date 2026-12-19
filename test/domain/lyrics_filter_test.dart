import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/domain/entities/lyrics_filter.dart';
import 'package:lrc_generator/domain/entities/lyrics_status.dart';

void main() {
  const lrc = LyricsStatus(LyricsSource.lrcFile, LyricsTiming.synced);
  const ttml = LyricsStatus(LyricsSource.ttmlFile, LyricsTiming.synced);
  const tags = LyricsStatus(LyricsSource.tags, LyricsTiming.plain);
  const none = LyricsStatus.missing;

  Iterable<LyricsFilter> matching(LyricsStatus s) => LyricsFilter.values.where((f) => f.matches(s));

  test('each kind of stored lyrics matches the right filters', () {
    expect(matching(lrc), [LyricsFilter.all, LyricsFilter.hasLyrics, LyricsFilter.lyricsFile]);
    expect(matching(ttml), [LyricsFilter.all, LyricsFilter.hasLyrics, LyricsFilter.lyricsFile]);
    expect(matching(tags), [LyricsFilter.all, LyricsFilter.hasLyrics, LyricsFilter.embedded]);
    expect(matching(none), [LyricsFilter.all, LyricsFilter.none]);
  });
}
