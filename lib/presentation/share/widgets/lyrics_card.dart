import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/text/bidi.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/entities/lyrics_credit.dart';
import '../../../domain/entities/share_card_style.dart';
import '../../../domain/entities/song.dart';

/// A shareable picture of a few lyric lines. Laid out at a fixed [width] so every export looks the same.
class LyricsCard extends StatelessWidget {
  const LyricsCard({
    super.key,
    required this.song,
    required this.lines,
    required this.style,
    this.artwork,
    this.credit,
  });

  static const width = 360.0;

  final Song song;
  final List<LyricLine> lines;
  final ShareCardStyle style;
  final Uint8List? artwork;
  final LyricsCredit? credit;

  @override
  Widget build(BuildContext context) {
    final art = artwork;
    final showHeader = style.showDetails || (style.showArtwork && art != null);

    return SizedBox(
      width: width,
      height: width / style.shape.aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _Background(art: style.background == CardBackground.blurredArt ? art : null),
            Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showHeader) _Header(song: song, art: style.showArtwork ? art : null, details: style.showDetails),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: width - 56,
                          child: _Lines(lines: lines),
                        ),
                      ),
                    ),
                  ),
                  _Footer(credit: credit),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Background extends StatelessWidget {
  const _Background({required this.art});

  final Uint8List? art;

  @override
  Widget build(BuildContext context) {
    final art = this.art;
    if (art == null) {
      return const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF262626), Color(0xFF0A0A0A)],
          ),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 36, sigmaY: 36, tileMode: TileMode.clamp),
          child: Transform.scale(scale: 1.3, child: Image.memory(art, fit: BoxFit.cover)),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black.withValues(alpha: 0.25), Colors.black.withValues(alpha: 0.6)],
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.song, required this.art, required this.details});

  final Song song;
  final Uint8List? art;
  final bool details;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        spacing: 12,
        children: [
          if (art != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(art!, width: 52, height: 52, fit: BoxFit.cover),
            ),
          if (details)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  if (song.artist.isNotEmpty)
                    Text(
                      song.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines({required this.lines});

  final List<LyricLine> lines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        for (final line in lines)
          Text(
            line.text,
            textDirection: directionOf(line.text),
            style: TextStyle(
              color: Colors.white.withValues(alpha: line.isBackground ? 0.75 : 1),
              fontSize: line.isBackground ? 19 : 26,
              height: 1.2,
              fontWeight: FontWeight.w800,
              fontStyle: line.isBackground ? FontStyle.italic : FontStyle.normal,
            ),
          ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.credit});

  final LyricsCredit? credit;

  @override
  Widget build(BuildContext context) {
    final credit = this.credit;
    TextStyle style(double size, double alpha) => TextStyle(
      color: Colors.white.withValues(alpha: alpha),
      fontSize: size,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          if (credit != null)
            Text(
              [credit.source, if (credit.contributor != null) 'by ${credit.contributor}'].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style(10, 0.65),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(ShareCardStyle.watermark, style: style(9, 0.55)),
            ),
          ),
        ],
      ),
    );
  }
}
