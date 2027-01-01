import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../domain/entities/lyric_line.dart';
import '../../../domain/entities/lyrics_credit.dart';
import '../../../domain/now_playing/lyric_glance.dart';
import '../../common/credit_line.dart';
import '../../preview/widgets/preview_line.dart';
import '../now_playing_controller.dart';

/// The lyrics, following the song. Tap a line to jump the other app's player there.
class NowPlayingLyrics extends ConsumerStatefulWidget {
  const NowPlayingLyrics({super.key, required this.lines, this.credit});

  final List<LyricLine> lines;
  final LyricsCredit? credit;

  @override
  ConsumerState<NowPlayingLyrics> createState() => _NowPlayingLyricsState();
}

class _NowPlayingLyricsState extends ConsumerState<NowPlayingLyrics> {
  final _keys = <int, GlobalKey>{};

  void _follow(int index) {
    final context = _keys[index]?.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(context, alignment: 0.35, duration: AppMotion.standard, curve: AppMotion.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    final seconds = nowPlayingSecondsProvider.select((s) => s.value ?? 0);
    final playing = ref.watch(nowPlayingSecondsProvider.select((s) => playingLine(lines, s.value ?? 0)));
    ref.listen(nowPlayingSecondsProvider.select((s) => playingLine(lines, s.value ?? 0)), (_, index) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow(index));
    });

    return SingleChildScrollView(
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
                singer: null,
                showSinger: false,
                alignEnd: false,
                state: i == playing ? LineState.playing : (i < playing ? LineState.past : LineState.upcoming),
                onTap: () => ref.read(nowPlayingProvider.notifier).seekToLine(lines[i]),
                onLongPress: () {},
                position: seconds,
              ),
          if (widget.credit case final credit?) CreditLine(credit: credit, alignment: WrapAlignment.center),
        ],
      ),
    );
  }
}
