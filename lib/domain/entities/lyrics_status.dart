enum LyricsTiming { synced, plain, none }

enum LyricsSource {
  lrcFile,
  ttmlFile,
  tags,
  none;

  bool get isFile => this == lrcFile || this == ttmlFile;
}

/// Where a song's lyrics are and how they are timed, without the lyrics themselves.
/// Small enough to keep for every song in the library.
class LyricsStatus {
  const LyricsStatus(this.source, this.timing);

  static const missing = LyricsStatus(LyricsSource.none, LyricsTiming.none);

  final LyricsSource source;
  final LyricsTiming timing;

  bool get exists => source != LyricsSource.none;

  @override
  bool operator ==(Object other) => other is LyricsStatus && other.source == source && other.timing == timing;

  @override
  int get hashCode => Object.hash(source, timing);
}

/// Lyrics already stored for a song, and where they were found.
class StoredLyrics {
  const StoredLyrics({required this.text, required this.source, required this.timing});

  static const missing = StoredLyrics(text: '', source: LyricsSource.none, timing: LyricsTiming.none);

  final String text;
  final LyricsSource source;
  final LyricsTiming timing;

  bool get exists => source != LyricsSource.none;

  LyricsStatus get status => LyricsStatus(source, timing);
}
