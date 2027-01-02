import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/app_icon.dart';
import '../../core/ui/list_row.dart';
import '../../core/ui/segmented.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/song.dart';
import '../../domain/formats/time_format.dart';
import '../../domain/repositories/video_maker.dart';
import '../../domain/video/lyric_video.dart';
import '../player/player_controller.dart';
import '../providers.dart';
import '../sync/sync_controller.dart';

sealed class _Making {
  const _Making();
}

final class _Idle extends _Making {
  const _Idle({this.failed = false});

  final bool failed;
}

final class _InProgress extends _Making {
  const _InProgress(this.progress);

  final double progress;
}

final class _Done extends _Making {
  const _Done(this.path);

  final String path;
}

/// Turns the synced lyrics into a video to post: the song, its cover, and the lyrics as they are sung.
class VideoScreen extends ConsumerStatefulWidget {
  const VideoScreen({super.key, required this.song, required this.startLine});

  final Song song;

  /// The line the part starts at, as the preview was showing it.
  final int startLine;

  static Future<void> show(BuildContext context, Song song, int startLine) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => VideoScreen(song: song, startLine: startLine),
    ),
  );

  @override
  ConsumerState<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends ConsumerState<VideoScreen> {
  var _shape = VideoShape.vertical;
  var _style = VideoStyle.list;
  var _length = VideoLength.s30;
  late final List<LyricLine> _lines = videoLines(ref.read(syncProvider).lines);
  late int _from = () {
    final all = ref.read(syncProvider).lines;
    final playing = widget.startLine >= 0 && widget.startLine < all.length ? all[widget.startLine] : null;
    return playing == null ? 0 : _lines.indexOf(playing).clamp(0, _lines.length);
  }();
  _Making _making = const _Idle();
  Uint8List? _still;
  int _stillRequest = 0;

  VideoMaker get _maker => ref.read(videoMakerProvider);

  VideoRequest _request(Uint8List? cover) =>
      VideoRequest(song: widget.song, lines: _lines, shape: _shape, style: _style, cover: cover);

  ({double start, double end}) get _part => videoPart(_lines, _from, _length, ref.read(playerProvider).duration);

  @override
  void dispose() {
    if (_making is _InProgress) _maker.cancel();
    super.dispose();
  }

  /// A finished video belongs to the choices it was made with; changing one means making it again.
  void _change(VoidCallback change) {
    if (_making is _InProgress) return;
    setState(() {
      change();
      _making = const _Idle();
    });
    _refreshStill();
  }

  Future<void> _refreshStill() async {
    final request = ++_stillRequest;
    final cover = await ref.read(cardArtworkProvider(widget.song).future);
    // Half a second in, so the first line has arrived.
    final still = await _maker.still(_request(cover), _part.start + 1.1);
    if (mounted && request == _stillRequest) setState(() => _still = still);
  }

  Future<void> _make() async {
    final screen = ref.read(screenAwakeProvider);
    ref.read(playerProvider.notifier).pause();
    setState(() => _making = const _InProgress(0));
    await screen.keepOn(true);
    try {
      final cover = await ref.read(cardArtworkProvider(widget.song).future);
      final part = _part;
      final path = await _maker.make(
        _request(cover),
        start: part.start,
        end: part.end,
        onProgress: (p) {
          if (mounted && _making is _InProgress) setState(() => _making = _InProgress(p));
        },
      );
      if (mounted) setState(() => _making = path == null ? const _Idle() : _Done(path));
    } catch (_) {
      if (mounted) setState(() => _making = const _Idle(failed: true));
    } finally {
      await screen.keepOn(false);
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_refreshStill);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final part = _part;
    final making = _making;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Make a lyric video', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _lines.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Sync the lyrics first: a video needs their times.',
                style: TextStyle(fontSize: 15, color: colors.mutedForeground),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.42),
                    child: AspectRatio(
                      aspectRatio: _shape == VideoShape.vertical ? 9 / 16 : 16 / 9,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: ColoredBox(
                          color: colors.secondary,
                          child: _still == null
                              ? null
                              : Image.memory(_still!, fit: BoxFit.cover, gaplessPlayback: true),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _Label('Shape'),
                Segmented(
                  values: VideoShape.values,
                  selected: _shape,
                  labelOf: (s) => s == VideoShape.vertical ? 'Vertical' : 'Landscape',
                  onSelected: (s) => _change(() => _shape = s),
                  expand: true,
                ),
                const SizedBox(height: 16),
                _Label('Style'),
                Segmented(
                  values: VideoStyle.values,
                  selected: _style,
                  labelOf: (s) => s == VideoStyle.list ? 'Sing along' : 'Big line',
                  onSelected: (s) => _change(() => _style = s),
                  expand: true,
                ),
                const SizedBox(height: 16),
                _Label('Length'),
                Segmented(
                  values: VideoLength.values,
                  selected: _length,
                  labelOf: (l) => l.seconds == null ? 'Full' : '${l.seconds} s',
                  onSelected: (l) => _change(() => _length = l),
                  expand: true,
                ),
                if (_length != VideoLength.whole) ...[
                  const SizedBox(height: 16),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: ListRow(
                        title: 'Starts at',
                        subtitle: '${formatClock(part.start)} to ${formatClock(part.end)} · ${_lines[_from].text}',
                        onTap: _chooseStart,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                ..._actions(making),
              ],
            ),
    );
  }

  List<Widget> _actions(_Making making) => switch (making) {
    _InProgress(:final progress) => [
      Text(
        'Making the video… ${(progress * 100).round()}%',
        style: TextStyle(fontSize: 15, color: context.colors.mutedForeground),
      ),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: LinearProgressIndicator(value: progress, minHeight: 6),
      ),
      const SizedBox(height: 12),
      AppButton(onPressed: _maker.cancel, label: 'Stop', variant: ButtonVariant.secondary, height: 52),
    ],
    _Done(:final path) => [
      AppButton(
        onPressed: () => ref.read(imageShareProvider).shareVideo(path),
        icon: AppIcons.share,
        label: 'Share video',
        height: 52,
      ),
    ],
    _Idle(:final failed) => [
      if (failed)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            "The video couldn't be made. Try a shorter part.",
            style: TextStyle(fontSize: 14, color: context.colors.mutedForeground),
          ),
        ),
      AppButton(onPressed: _make, icon: AppIcons.video, label: 'Make video', height: 52),
    ],
  };

  Future<void> _chooseStart() async {
    final chosen = await showModalBottomSheet<int>(
      context: context,
      sheetAnimationStyle: AppMotion.sheetStyle,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Starts at', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            for (final (i, line) in _lines.indexed)
              ListRow(
                title: line.text,
                subtitle: formatClock(line.time ?? line.firstWordTime!),
                trailing: i == _from ? AppIcon(AppIcons.check, color: context.colors.primary) : null,
                onTap: () => Navigator.of(context).pop(i),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) _change(() => _from = chosen);
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(
      text,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.colors.mutedForeground),
    ),
  );
}
