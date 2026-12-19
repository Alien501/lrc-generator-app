import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/lyrics_credit.dart';

/// "Lyrics from Unison · by NooBot", each part a link. Shown wherever fetched lyrics are shown.
class CreditLine extends StatelessWidget {
  const CreditLine({super.key, required this.credit, this.alignment = WrapAlignment.start});

  final LyricsCredit credit;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(fontSize: 12, color: context.colors.mutedForeground);

    return Wrap(
      alignment: alignment,
      children: [
        _Link(text: credit.source, url: credit.url, style: muted),
        if (credit.contributor case final name?) ...[
          Text(' · by ', style: muted),
          _Link(text: name, url: credit.contributorUrl, style: muted),
        ],
      ],
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.text, required this.url, required this.style});

  final String text;
  final String? url;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (url == null) return Text(text, style: style);
    return GestureDetector(
      onTap: () => launchUrl(Uri.parse(url!), mode: LaunchMode.externalApplication),
      child: Text(
        text,
        style: style.copyWith(decoration: TextDecoration.underline, fontWeight: FontWeight.w600),
      ),
    );
  }
}
