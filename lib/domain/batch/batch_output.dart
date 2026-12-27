import '../entities/lrc_meta.dart';
import '../entities/lyric_line.dart';
import '../entities/lyrics_result.dart';
import '../formats/lrc_builder.dart';
import '../formats/parsed_lyrics.dart';
import '../formats/time_format.dart';
import '../formats/ttml_builder.dart';
import 'song_match.dart';

enum BatchFormat {
  line('LRC', 'Line by line. Works in every player that shows lyrics.'),
  word(
    'LRC, word by word',
    'Words light up one by one where the lyrics have it. Some players show the word times as text.',
  ),
  ttml('TTML', 'Apple Music style. Keeps singers, background vocals and syllables, for players that read it.');

  const BatchFormat(this.label, this.about);

  final String label;
  final String about;
}

enum BatchDestination {
  file('Beside each song'),
  tags("Into each song's tags");

  const BatchDestination(this.label);

  final String label;
}

/// Downloaded lyrics in the chosen format, credited to where they came from. Null when they are not timed.
({String extension, String content})? convertLyrics(FetchedLyrics fetched, SongFacts song, BatchFormat format) {
  final parsed = parseLyrics(fetched.content);
  if (!parsed.isSynced) return null;
  if (format == BatchFormat.ttml && fetched.extension == 'ttml') return (extension: 'ttml', content: fetched.content);

  final mode = format == BatchFormat.line ? SyncMode.line : parsed.mode;
  final lines = [for (final line in parsed.lines) line.withTime(line.time ?? line.firstWordTime)];
  if (format == BatchFormat.ttml) {
    return (
      extension: 'ttml',
      content: buildTtml(
        lines,
        mode,
        singers: parsed.singers,
        duration: song.duration > 0 ? song.duration : null,
      ),
    );
  }
  final credit = fetched.credit;
  final meta = LrcMeta(
    title: song.title,
    artist: song.artist,
    album: song.album,
    length: song.duration > 0 ? formatClock(song.duration) : '',
    by: credit.contributor == null ? credit.source : '${credit.source}, by ${credit.contributor}',
  );
  return (extension: 'lrc', content: buildLrc(lines, mode, meta));
}
