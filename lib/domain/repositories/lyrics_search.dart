import '../entities/lyrics_result.dart';

/// One online lyrics provider.
abstract interface class LyricsSearch {
  LyricsProvider get provider;

  Future<List<LyricsResult>> search(String query);

  Future<FetchedLyrics> fetch(LyricsResult result);
}

class LyricsSearchException implements Exception {
  const LyricsSearchException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The provider asked for fewer requests; trying again a little later will work.
class LyricsBusyException extends LyricsSearchException {
  const LyricsBusyException(super.message);
}
