import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_icon.dart';
import '../../core/ui/button_group.dart';
import '../../domain/entities/export_format.dart';
import '../../domain/entities/lrc_meta.dart';
import '../../domain/entities/song.dart';
import '../../domain/formats/time_format.dart';
import '../player/player_controller.dart';
import 'save_actions.dart';

/// Port of the web `SaveCard`: LRC header fields, then save next to the song, embed, save as, share or copy.
/// SRT (subtitles for lyric videos) can be saved as, shared or copied.
class SaveSheet extends ConsumerStatefulWidget {
  const SaveSheet({super.key, required this.song});

  final Song song;

  static Future<void> show(BuildContext context, Song song) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SaveSheet(song: song),
  );

  @override
  ConsumerState<SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends ConsumerState<SaveSheet> {
  late final _fields = {
    'Title': TextEditingController(text: widget.song.title),
    'Artist': TextEditingController(text: widget.song.artist),
    'Album': TextEditingController(text: widget.song.album),
    'Lyricist': TextEditingController(),
    'Length': TextEditingController(text: formatClock(ref.read(playerProvider).duration)),
    'By': TextEditingController(),
  };
  bool _busy = false;
  ExportFormat _format = ExportFormat.lrc;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  LrcMeta get _meta => LrcMeta(
    title: _fields['Title']!.text,
    artist: _fields['Artist']!.text,
    album: _fields['Album']!.text,
    lyricist: _fields['Lyricist']!.text,
    length: _fields['Length']!.text,
    by: _fields['By']!.text,
  );

  Future<void> _run(Future<String> Function(SaveActions actions) action) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = context.colors.destructive;
    try {
      final message = await action(ref.read(saveActionsProvider));
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on Exception catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not save: $e', style: TextStyle(color: errorColor)),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String> _embed(SaveActions a) async {
    await a.embedInTags(widget.song, _meta);
    return "Lyrics written into the song's tags";
  }

  Future<String> _saveAs(SaveActions a) async =>
      await a.saveAs(widget.song, _format, _meta) ? 'Lyrics saved' : 'Not saved';

  Future<String> _share(SaveActions a) async {
    await a.share(widget.song, _format, _meta);
    return 'Shared';
  }

  Future<String> _copy(SaveActions a) async {
    await a.copy(_format, _meta);
    return '${_format.label} copied';
  }

  Widget _action(AppIcons icon, String label, Future<String> Function(SaveActions) action) => AppButton(
    onPressed: _busy ? null : () => _run(action),
    icon: icon,
    label: label,
    variant: ButtonVariant.secondary,
  );

  @override
  Widget build(BuildContext context) {
    final song = widget.song;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Save / Download', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  ButtonGroup(
                    children: [
                      for (final format in ExportFormat.values)
                        AppButton(
                          onPressed: () => setState(() => _format = format),
                          label: format.label,
                          height: 32,
                          variant: format == _format ? ButtonVariant.primary : ButtonVariant.secondary,
                        ),
                    ],
                  ),
                ],
              ),
              if (_format == ExportFormat.lrc)
                for (final MapEntry(key: label, value: controller) in _fields.entries)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      TextField(controller: controller),
                    ],
                  )
              else
                Text(
                  _format == ExportFormat.ttml
                      ? 'The Apple Music / Better Lyrics format. Keeps singers, background vocals and syllables.'
                      : 'Subtitles for lyric videos: each line stays on screen until the next one starts.',
                  style: TextStyle(fontSize: 13, height: 1.4, color: context.colors.mutedForeground),
                ),
              const Divider(),
              if (_format.isLyricsFile && !song.isCopy) ...[
                AppButton(
                  onPressed: _busy
                      ? null
                      : () => _run((a) async => 'Saved to ${await a.saveBesideSong(song, _format, _meta)}'),
                  icon: AppIcons.download,
                  label: 'Save .${_format.extension} next to the song',
                  height: 44,
                ),
                Row(
                  spacing: 8,
                  children: [
                    if (_format == ExportFormat.lrc) Expanded(child: _action(AppIcons.tag, 'Embed in tags', _embed)),
                    Expanded(child: _action(AppIcons.export, 'Save as…', _saveAs)),
                  ],
                ),
              ] else ...[
                if (song.isCopy)
                  Text(
                    'The app was given a copy of this song, not the original file. '
                    'Choose where to save the lyrics.',
                    style: TextStyle(fontSize: 13, height: 1.4, color: context.colors.mutedForeground),
                  ),
                AppButton(
                  onPressed: _busy ? null : () => _run(_saveAs),
                  icon: AppIcons.export,
                  label: 'Save .${_format.extension} as…',
                  height: 44,
                ),
              ],
              Row(
                spacing: 8,
                children: [
                  Expanded(child: _action(AppIcons.share, 'Share', _share)),
                  Expanded(child: _action(AppIcons.copy, 'Copy', _copy)),
                ],
              ),
              AppButton(
                onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                label: 'Sync another!',
                variant: ButtonVariant.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
