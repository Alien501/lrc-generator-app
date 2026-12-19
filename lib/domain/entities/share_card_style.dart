enum CardBackground {
  blurredArt('Blurred art'),
  solid('Solid');

  const CardBackground(this.label);

  final String label;
}

enum CardShape {
  square('Square', 1),
  story('Story', 9 / 16);

  const CardShape(this.label, this.aspectRatio);

  final String label;
  final double aspectRatio;
}

/// How shared lyric cards look. Saved, so every card matches the last one.
class ShareCardStyle {
  const ShareCardStyle({
    this.background = CardBackground.blurredArt,
    this.shape = CardShape.square,
    this.showArtwork = true,
    this.showDetails = true,
  });

  final CardBackground background;
  final CardShape shape;
  final bool showArtwork;
  final bool showDetails;

  static const maxLines = 5;

  /// Always on every card: a small, fixed mark so shared cards lead back to the site.
  static const watermark = 'LRC Generator · lrc-gen.alien501.in';

  ShareCardStyle copyWith({CardBackground? background, CardShape? shape, bool? showArtwork, bool? showDetails}) =>
      ShareCardStyle(
        background: background ?? this.background,
        shape: shape ?? this.shape,
        showArtwork: showArtwork ?? this.showArtwork,
        showDetails: showDetails ?? this.showDetails,
      );
}
