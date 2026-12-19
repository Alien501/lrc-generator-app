import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/button_group.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/singer.dart';
import '../../domain/entities/song.dart';
import '../fetch/widgets/credit_line.dart';
import '../player/player_controller.dart';
import '../player/widgets/music_player.dart';
import '../share/share_card_screen.dart';
import '../sync/sync_controller.dart';
import 'widgets/preview_line.dart';

/// The line playing now. Recomputed as the song plays, but only changes when the line does.
final playingLineProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(syncProvider).lineAt(ref.watch(playerProvider.select((p) => p.position))),
);

/// The lyrics played back the way a music player shows them, to check the sync by eye.
class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({super.key, required this.song});

  final Song song;

  static Future<void> show(BuildContext context, Song song) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PreviewScreen(song: song)));

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  final _keys = <int, GlobalKey>{};

  void _follow(int index) {
    final context = _keys[index]?.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.35,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(syncProvider.select((s) => s.lines));
    final singers = ref.watch(syncProvider.select((s) => s.singers));
    final credit = ref.watch(syncProvider.select((s) => s.credit));
    final playing = ref.watch(playingLineProvider);

    ref.listen(playingLineProvider, (_, index) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow(index));
    });

    return Scaffold(
      backgroundColor: context.colors.card,
      appBar: AppBar(
        backgroundColor: context.colors.card,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Share lyrics',
            onPressed: () => ShareCardScreen.show(context, widget.song, _shareStart(lines, playing)),
            icon: AppIcon(AppIcons.share, color: context.colors.primary),
          ),
        ],
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Preview', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text(widget.song.title, style: TextStyle(fontSize: 12, color: context.colors.mutedForeground)),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 240),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    for (var i = 0; i < lines.length; i++)
                      if (!lines[i].isBlank)
                        PreviewLine(
                          key: _keys.putIfAbsent(i, GlobalKey.new),
                          line: lines[i],
                          singer: _singerOf(lines[i], singers),
                          showSinger: lines[i].singer != null && lines[i].singer != _previousSinger(lines, i),
                          alignEnd: _isSecondVoice(lines[i], singers),
                          state: i == playing ? LineState.playing : (i < playing ? LineState.past : LineState.upcoming),
                          onTap: () => _seekTo(lines[i]),
                          onLongPress: () => ShareCardScreen.show(context, widget.song, [i]),
                        ),
                    if (credit != null) CreditLine(credit: credit, alignment: WrapAlignment.center),
                  ],
                ),
              ),
            ),
            const _Controls(),
          ],
        ),
      ),
    );
  }

  /// The playing line and the one after it, or the first two lines before anything plays.
  static List<int> _shareStart(List<LyricLine> lines, int playing) => [
    for (var i = playing < 0 ? 0 : playing; i < lines.length; i++)
      if (!lines[i].isBlank) i,
  ].take(2).toList();

  void _seekTo(LyricLine line) {
    final start = line.time ?? line.firstWordTime;
    if (start != null) ref.read(playerProvider.notifier).seek(start);
  }

  static Singer? _singerOf(LyricLine line, List<Singer> singers) =>
      singers.where((s) => s.id == line.singer).firstOrNull;

  static String? _previousSinger(List<LyricLine> lines, int index) {
    for (var i = index - 1; i >= 0; i--) {
      if (!lines[i].isBlank) return lines[i].singer;
    }
    return null;
  }

  /// Duets read like a conversation: every other solo voice sits on the right.
  static bool _isSecondVoice(LyricLine line, List<Singer> singers) {
    final solos = [
      for (final s in singers)
        if (!s.isGroup) s.id,
    ];
    return solos.indexOf(line.singer ?? '').isOdd;
  }
}

class _Controls extends ConsumerWidget {
  const _Controls();

  static const _step = 0.05;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.read(syncProvider.notifier);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
      decoration: BoxDecoration(
        color: context.colors.card,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: Column(
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Everything early or late? Shift all timings.',
                  style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
                ),
              ),
              ButtonGroup(
                children: [
                  AppButton(
                    onPressed: () => sync.shiftAll(-_step),
                    icon: AppIcons.chevronLeft,
                    label: '50 ms',
                    height: 32,
                    variant: ButtonVariant.secondary,
                    tooltip: 'Earlier',
                  ),
                  AppButton(
                    onPressed: () => sync.shiftAll(_step),
                    icon: AppIcons.chevronRight,
                    label: '50 ms',
                    height: 32,
                    variant: ButtonVariant.secondary,
                    tooltip: 'Later',
                  ),
                ],
              ),
            ],
          ),
          const MusicPlayer(),
        ],
      ),
    );
  }
}
