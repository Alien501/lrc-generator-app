import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../domain/entities/song.dart';
import '../../fetch/fetch_sheet.dart';
import '../../sync/auto_sync/auto_sync_sheet.dart';
import '../../sync/line_sync_screen.dart';
import '../../sync/sync_controller.dart';

class LyricsEditor extends ConsumerStatefulWidget {
  const LyricsEditor({super.key, required this.song, required this.typing});

  final Song song;

  /// The keyboard is up: the Scaffold keeps its height from this widget, so the screen passes it down.
  final bool typing;

  @override
  ConsumerState<LyricsEditor> createState() => _LyricsEditorState();
}

class _LyricsEditorState extends ConsumerState<LyricsEditor> {
  late final _text = TextEditingController(text: ref.read(syncProvider).text);
  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  SyncController get _sync => ref.read(syncProvider.notifier);

  /// LRC put into the box is shown without its timestamps; the session keeps them.
  void _input(String content) {
    _sync.input(content);
    final session = ref.read(syncProvider);
    if (session.loadedSynced && _text.text != session.text) _text.text = session.text;
  }

  Future<void> _paste() async {
    final content = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (content == null) return;
    _sync.input(content);
    _text.text = ref.read(syncProvider).text;
  }

  void _clear() {
    _sync.clear();
    _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final empty = !ref.watch(syncProvider.select((s) => s.hasText));
    final typing = widget.typing;

    // Lines edited on the sync screens show up here; while typing, the box is the source of truth.
    ref.listen(syncProvider.select((s) => s.text), (_, text) {
      if (!_focus.hasFocus && _text.text != text) _text.text = text;
    });

    return Column(
      spacing: 6,
      children: [
        Row(
          children: [
            AppButton(onPressed: _paste, label: 'Paste', variant: ButtonVariant.ghost, height: 34, padding: _tight),
            AppButton(
              onPressed: empty ? null : () => Clipboard.setData(ClipboardData(text: _text.text)),
              label: 'Copy',
              variant: ButtonVariant.ghost,
              height: 34,
              padding: _tight,
            ),
            AppButton(
              onPressed: empty ? null : _clear,
              label: 'Clear',
              variant: ButtonVariant.ghost,
              height: 34,
              padding: _tight,
            ),
            const Spacer(),
            if (typing)
              AppButton(
                onPressed: _focus.unfocus,
                label: 'Done',
                variant: ButtonVariant.secondary,
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 14),
              )
            else
              AppButton(
                onPressed: () => FetchSheet.show(context, widget.song),
                icon: AppIcons.search,
                label: 'Fetch lyrics',
                variant: ButtonVariant.secondary,
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
          ],
        ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  onChanged: _input,
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  keyboardType: TextInputType.multiline,
                  style: const TextStyle(fontSize: 15, height: 1.6),
                  decoration: const InputDecoration(
                    hintText: 'Paste or type the lyrics, one line each',
                    contentPadding: EdgeInsets.all(16),
                  ),
                ),
              ),
              // New songs often have no lyrics anywhere yet: auto-sync can write a first draft.
              if (empty && !typing)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: AppButton(
                    onPressed: () => AutoSyncSheet.show(
                      context,
                      onWrote: () =>
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => LineSyncScreen(song: widget.song))),
                    ),
                    icon: AppIcons.autoSync,
                    label: 'Write them from the song',
                    variant: ButtonVariant.raised,
                    height: 44,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static const _tight = EdgeInsets.symmetric(horizontal: 8);
}
