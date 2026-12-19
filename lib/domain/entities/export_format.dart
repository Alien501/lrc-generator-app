enum ExportFormat {
  lrc('LRC', 'lrc'),
  ttml('TTML', 'ttml'),
  srt('SRT', 'srt');

  const ExportFormat(this.label, this.extension);

  final String label;
  final String extension;

  /// Formats a music player can pick up when saved next to the song.
  bool get isLyricsFile => this != ExportFormat.srt;
}
