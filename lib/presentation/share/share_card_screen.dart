import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/toggle_chips.dart';
import '../../domain/entities/share_card_style.dart';
import '../../domain/entities/song.dart';
import '../providers.dart';
import '../settings/settings_controller.dart';
import '../sync/sync_controller.dart';
import 'widgets/lyrics_card.dart';

/// Pick a few lines and share them as a picture. The look is saved for next time.
class ShareCardScreen extends ConsumerStatefulWidget {
  const ShareCardScreen({super.key, required this.song, required this.initialLines});

  final Song song;
  final List<int> initialLines;

  static Future<void> show(BuildContext context, Song song, List<int> lines) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ShareCardScreen(song: song, initialLines: lines),
    ),
  );

  @override
  ConsumerState<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends ConsumerState<ShareCardScreen> {
  final _card = GlobalKey();
  late final Set<int> _selected = widget.initialLines.toSet();
  bool _sharing = false;

  ShareCardStyle get _style => ref.watch(settingsProvider.select((s) => s.value?.shareCard)) ?? const ShareCardStyle();

  void _restyle(ShareCardStyle Function(ShareCardStyle) change) =>
      ref.read(settingsProvider.notifier).change((s) => s.copyWith(shareCard: change(s.shareCard)));

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary = _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ImageByteFormat.png);
      await ref.read(imageShareProvider).sharePng(png!.buffer.asUint8List(), '${widget.song.fileName}-lyrics');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(syncProvider);
    final art = ref.watch(cardArtworkProvider(widget.song)).value;
    final style = _style;
    final lines = [for (final i in _selected.toList()..sort()) session.lines[i]];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Share lyrics', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: context.colors.card,
        surfaceTintColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: AppButton(
              onPressed: _sharing || lines.isEmpty ? null : _share,
              icon: AppIcons.share,
              label: 'Share',
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 460),
              child: FittedBox(
                child: RepaintBoundary(
                  key: _card,
                  child: LyricsCard(
                    song: widget.song,
                    lines: lines,
                    style: style,
                    artwork: art,
                    credit: session.credit,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _Option(
            title: 'Lines',
            trailing: AppButton(
              onPressed: () => _chooseLines(context),
              label: '${lines.length} of ${ShareCardStyle.maxLines}',
              icon: AppIcons.edit,
              variant: ButtonVariant.outline,
              height: 32,
            ),
          ),
          _Option(
            title: 'Shape',
            trailing: ToggleChips(
              values: CardShape.values,
              selected: style.shape,
              labelOf: (s) => s.label,
              padding: EdgeInsets.zero,
              onSelected: (shape) => _restyle((s) => s.copyWith(shape: shape)),
            ),
          ),
          _Option(
            title: 'Background',
            trailing: ToggleChips(
              values: CardBackground.values,
              selected: style.background,
              labelOf: (b) => b.label,
              padding: EdgeInsets.zero,
              onSelected: (background) => _restyle((s) => s.copyWith(background: background)),
            ),
          ),
          _Toggle(
            title: 'Album art',
            value: style.showArtwork,
            onChanged: (v) => _restyle((s) => s.copyWith(showArtwork: v)),
          ),
          _Toggle(
            title: 'Song title and artist',
            value: style.showDetails,
            onChanged: (v) => _restyle((s) => s.copyWith(showDetails: v)),
          ),
          if (session.credit != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'The lyrics credit is always shown, as the provider asks.',
                style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _chooseLines(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => StatefulBuilder(
      builder: (context, setSheetState) {
        final lines = ref.read(syncProvider).lines;
        void toggle(int i) {
          setState(() => _selected.contains(i) ? _selected.remove(i) : _selected.add(i));
          setSheetState(() {});
        }

        return ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Choose up to ${ShareCardStyle.maxLines} lines',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            for (var i = 0; i < lines.length; i++)
              if (!lines[i].isBlank)
                CheckboxListTile(
                  value: _selected.contains(i),
                  dense: true,
                  title: Text(lines[i].text),
                  onChanged: _selected.contains(i) || _selected.length < ShareCardStyle.maxLines
                      ? (_) => toggle(i)
                      : null,
                ),
          ],
        );
      },
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({required this.title, required this.trailing});

  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 12,
        children: [
          SizedBox(
            width: 96,
            child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: trailing),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.title, required this.value, required this.onChanged});

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    dense: true,
    title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    value: value,
    onChanged: onChanged,
  );
}
