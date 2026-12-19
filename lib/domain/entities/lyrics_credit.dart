/// Where fetched lyrics came from. Shown wherever the lyrics are shown, as the providers ask.
class LyricsCredit {
  const LyricsCredit({required this.source, required this.url, this.contributor, this.contributorUrl});

  /// e.g. "Lyrics from Unison".
  final String source;
  final String url;

  /// The person who submitted the lyrics, when the provider names one.
  final String? contributor;
  final String? contributorUrl;
}
