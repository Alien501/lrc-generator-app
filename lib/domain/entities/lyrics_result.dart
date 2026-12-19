import 'lyrics_credit.dart';

enum LyricsProvider {
  lrclib('LRCLIB', 'https://lrclib.net'),
  lrcRed('LRC.RED', 'https://lrc.red'),
  unison('Unison', 'https://unison.betterlyrics.org');

  const LyricsProvider(this.label, this.homepage);

  final String label;
  final String homepage;
}

/// How a search result is timed, when the provider says so before downloading.
enum ResultTiming {
  word('Word'),
  line('Line'),
  plain('Plain'),
  unknown('…');

  const ResultTiming(this.label);

  final String label;
}

class LyricsResult {
  const LyricsResult({
    required this.provider,
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.timing,
    required this.credit,
    this.duration,
    this.coverUrl,
  });

  final LyricsProvider provider;
  final String id;
  final String title;
  final String artist;
  final String album;
  final ResultTiming timing;
  final LyricsCredit credit;

  /// Seconds, when known.
  final double? duration;
  final String? coverUrl;

  /// Within the ±2 s the providers themselves use to match a recording.
  bool matchesLength(double songDuration) =>
      duration != null && songDuration > 0 && (duration! - songDuration).abs() <= 2;

  @override
  bool operator ==(Object other) => other is LyricsResult && other.provider == provider && other.id == id;

  @override
  int get hashCode => Object.hash(provider, id);
}

/// Lyrics downloaded from a provider: LRC, TTML or plain text, with the credit they need.
class FetchedLyrics {
  const FetchedLyrics({required this.content, required this.extension, required this.credit});

  final String content;

  /// `lrc`, `ttml` or `txt`, for saving the download as it came.
  final String extension;
  final LyricsCredit credit;
}
