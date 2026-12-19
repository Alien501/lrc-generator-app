import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_card.dart';
import '../../../core/ui/button_group.dart';
import '../../../domain/entities/song.dart';
import '../../fetch/fetch_sheet.dart';
import '../../sync/sync_controller.dart';

/// Port of the web `LyricInput`: paste, copy, clear, fetch online, and the text itself.
class LyricsEditor extends ConsumerStatefulWidget {
  const LyricsEditor({super.key, required this.song});

  final Song song;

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

    // Lines edited on the sync screens show up here; while typing, the box is the source of truth.
    ref.listen(syncProvider.select((s) => s.text), (_, text) {
      if (!_focus.hasFocus && _text.text != text) _text.text = text;
    });

    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        spacing: 10,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ButtonGroup(
                children: [
                  AppButton(onPressed: _paste, label: 'Paste', variant: ButtonVariant.secondary, height: 32),
                  AppButton(
                    onPressed: empty ? null : () => Clipboard.setData(ClipboardData(text: _text.text)),
                    label: 'Copy',
                    variant: ButtonVariant.secondary,
                    height: 32,
                  ),
                  AppButton(
                    onPressed: empty ? null : _clear,
                    label: 'Clear',
                    variant: ButtonVariant.destructive,
                    height: 32,
                  ),
                ],
              ),
              AppButton(onPressed: () => FetchSheet.show(context, widget.song), label: 'Fetch lyrics', height: 32),
            ],
          ),
          Expanded(
            child: TextField(
              controller: _text,
              focusNode: _focus,
              onChanged: _input,
              expands: true,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              keyboardType: TextInputType.multiline,
              style: const TextStyle(fontSize: 14, height: 1.5),
              decoration: const InputDecoration(hintText: 'Enter your lyrics here'),
            ),
          ),
        ],
      ),
    );
  }
}
