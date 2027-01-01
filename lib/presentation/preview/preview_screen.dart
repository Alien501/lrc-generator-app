import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_motion.dart';
import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/singer.dart';
import '../../domain/entities/song.dart';
import '../common/artwork_backdrop.dart';
import '../common/credit_line.dart';
import '../player/player_controller.dart';
import '../player/widgets/music_player.dart';
import '../providers.dart';
import '../share/share_card_screen.dart';
import '../sync/sync_controller.dart';
import 'widgets/preview_line.dart';

/// The line playing now. Recomputed as the song plays, but only changes when the line does.
final playingLineProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(syncProvider).lineAt(ref.watch(playerProvider.select((p) => p.position))),
);

/// The lyrics played back the way a music player shows them: to check the sync by eye, or to sing along.
class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({super.key, required this.song, this.singAlong = false});

  final Song song;

  /// Starts playing at once and leaves out the timing tools.
  final bool singAlong;

  static Future<void> show(BuildContext context, Song song, {bool singAlong = false}) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PreviewScreen(song: song, singAlong: singAlong),
    ),
  );

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  final _keys = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    if (widget.singAlong) {
      Future.microtask(() {
        if (!ref.read(playerProvider).playing) ref.read(playerProvider.notifier).toggle();
      });
    }
  }

  void _follow(int index) {
    final context = _keys[index]?.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.35,
      duration: const Duration(milliseconds: 450),
      curve: AppMotion.easeInOut,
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

    final artwork = ref.watch(artworkProvider(widget.song)).value;
    final page = Scaffold(
      backgroundColor: artwork == null ? context.colors.page : Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  spacing: 4,
                  children: [
                    AppButton.icon(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: AppIcons.arrowBack,
                      tooltip: 'Back',
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            widget.singAlong ? 'Sing along' : 'Preview',
                            style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
                          ),
                        ],
                      ),
                    ),
                    AppButton.icon(
                      tooltip: 'Share lyrics',
                      onPressed: () => ShareCardScreen.show(context, widget.song, _shareStart(lines, playing)),
                      icon: AppIcons.share,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 240),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 18,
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
                          position: playerProvider.select((p) => p.position),
                        ),
                    if (credit != null) CreditLine(credit: credit, alignment: WrapAlignment.center),
                  ],
                ),
              ),
            ),
            _Controls(singAlong: widget.singAlong),
          ],
        ),
      ),
    );
    return ArtworkBackdrop(artwork: artwork, child: page);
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
    final voice = solos.indexOf(line.singer ?? '');
    return voice > 0 && voice.isOdd;
  }
}

class _Controls extends ConsumerStatefulWidget {
  const _Controls({required this.singAlong});

  final bool singAlong;

  @override
  ConsumerState<_Controls> createState() => _ControlsState();
}

/// Moving every stamp changes nothing else on screen, so the total so far is shown between the buttons.
class _ControlsState extends ConsumerState<_Controls> {
  static const _stepMs = 50;
  int _shiftMs = 0;

  void _shift(int ms) {
    ref.read(syncProvider.notifier).shiftAll(ms / 1000);
    setState(() => _shiftMs += ms);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
      child: Column(
        spacing: 6,
        children: [
          if (!widget.singAlong)
            Row(
              children: [
                Expanded(
                  child: Text('Shift all', style: TextStyle(fontSize: 13, color: colors.mutedForeground)),
                ),
                DecoratedBox(
                  decoration: ShapeDecoration(color: colors.secondary, shape: const StadiumBorder()),
                  child: Row(
                    children: [
                      AppButton(
                        onPressed: () => _shift(-_stepMs),
                        label: '−50',
                        height: 36,
                        variant: ButtonVariant.ghost,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        tooltip: '50 ms earlier',
                      ),
                      SizedBox(
                        width: 72,
                        child: Text(
                          '${_shiftMs > 0 ? '+' : ''}$_shiftMs ms',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFamily: AppFonts.mono),
                        ),
                      ),
                      AppButton(
                        onPressed: () => _shift(_stepMs),
                        label: '+50',
                        height: 36,
                        variant: ButtonVariant.ghost,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        tooltip: '50 ms later',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          const MusicPlayer(),
        ],
      ),
    );
  }
}
