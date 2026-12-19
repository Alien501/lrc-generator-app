enum LyricsTiming { synced, plain, none }

enum LyricsSource {
  lrcFile,
  ttmlFile,
  tags,
  none;

  bool get isFile => this == lrcFile || this == ttmlFile;
}

/// Lyrics already stored for a song, and where they were found.
class StoredLyrics {
  const StoredLyrics({required this.text, required this.source, required this.timing});

  static const missing = StoredLyrics(text: '', source: LyricsSource.none, timing: LyricsTiming.none);

  final String text;
  final LyricsSource source;
  final LyricsTiming timing;

  bool get exists => source != LyricsSource.none;
}
