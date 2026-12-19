import 'lyrics_status.dart';

enum LyricsFilter {
  all('All'),
  hasLyrics('With lyrics'),
  lyricsFile('Lyrics file'),
  embedded('Embedded'),
  none('No lyrics');

  const LyricsFilter(this.label);

  final String label;

  bool matches(StoredLyrics lyrics) => switch (this) {
    LyricsFilter.all => true,
    LyricsFilter.hasLyrics => lyrics.exists,
    LyricsFilter.lyricsFile => lyrics.source.isFile,
    LyricsFilter.embedded => lyrics.source == LyricsSource.tags,
    LyricsFilter.none => !lyrics.exists,
  };
}
