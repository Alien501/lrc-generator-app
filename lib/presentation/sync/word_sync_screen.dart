import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/text/bidi.dart';
import '../../core/theme/app_motion.dart';
import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/song.dart';
import '../common/credit_line.dart';
import '../settings/settings_controller.dart';
import 'sync_controller.dart';
import 'widgets/sync_bottom_bar.dart';
import 'widgets/sync_editor_bar.dart';
import 'widgets/sync_guide.dart';
import 'widgets/tracked_line.dart';
import 'widgets/word_editor.dart';
import 'widgets/word_sync_controls.dart';
import 'widgets/word_tools.dart';

/// Hold a button for each word, or slide through the line, in time with the singing.
/// Tap a word to fix its time or split it into syllables.
class WordSyncScreen extends ConsumerStatefulWidget {
  const WordSyncScreen({super.key, required this.song});

  final Song song;

  @override
  ConsumerState<WordSyncScreen> createState() => _WordSyncScreenState();
}

class _WordSyncScreenState extends ConsumerState<WordSyncScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(syncProvider.notifier).setMode(SyncMode.word));
    _showGuideOnce();
  }

  Future<void> _showGuideOnce() async {
    final settings = ref.read(settingsProvider.notifier);
    if ((await ref.read(settingsProvider.future)).wordGuideSeen || !mounted) return;
    await SyncGuide.show(context);
    await settings.change((s) => s.copyWith(wordGuideSeen: true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SyncEditorBar(song: widget.song),
            const Expanded(child: _ActiveLine()),
            SyncBottomBar(
              tools: WordTools(song: widget.song),
              controls: const WordSyncControls(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveLine extends ConsumerStatefulWidget {
  const _ActiveLine();

  @override
  ConsumerState<_ActiveLine> createState() => _ActiveLineState();
}

class _ActiveLineState extends ConsumerState<_ActiveLine> {
  /// The word open in the editor. It belongs to its line, so moving on closes it.
  ({int line, int word})? _editing;
  final _editorKey = GlobalKey();

  /// On a small phone the editor opens below the fold.
  void _bringEditorIntoView() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final editor = _editorKey.currentContext;
    if (editor == null) return;
    Scrollable.ensureVisible(
      editor,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      duration: AppMotion.toggle,
    );
  });

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(syncProvider.select((s) => s.lines));
    final active = ref.watch(syncProvider.select((s) => s.activeLine));
    final tracker = ref.watch(syncProvider.select((s) => s.tracker));
    if (active < 0 || active >= lines.length) return const SizedBox.shrink();

    // Blank lines have nothing to sync, so stepping skips them.
    final before = [
      for (var i = 0; i < active; i++)
        if (!lines[i].isBlank) i,
    ];
    final after = [
      for (var i = active + 1; i < lines.length; i++)
        if (!lines[i].isBlank) i,
    ];
    final line = lines[active];
    final editing = _editing;
    final selected = editing != null && editing.line == active && editing.word < line.words.length
        ? editing.word
        : null;

    void select(int word) {
      setState(() => _editing = (line: active, word: word));
      _bringEditorIntoView();
    }

    VoidCallback? goTo(int? index) => index == null ? null : () => ref.read(syncProvider.notifier).goToLine(index);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            _Neighbour(before.isEmpty ? '' : lines[before.last].text, onTap: goTo(before.lastOrNull)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton.icon(
                    onPressed: goTo(before.lastOrNull),
                    icon: AppIcons.chevronUp,
                    tooltip: 'Previous line',
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: AnimatedSwitcher(
                      duration: AppMotion.quick,
                      child: TrackedLine(
                        key: ValueKey(active),
                        line: line,
                        tracker: tracker,
                        selected: selected,
                        onSelect: select,
                      ),
                    ),
                  ),
                  AppButton.icon(onPressed: goTo(after.firstOrNull), icon: AppIcons.chevronDown, tooltip: 'Next line'),
                  if (selected != null)
                    WordEditor(
                      key: _editorKey,
                      index: selected,
                      onSelect: select,
                      onClose: () => setState(() => _editing = null),
                    ),
                ],
              ),
            ),
            _Neighbour(after.isEmpty ? '' : lines[after.first].text, onTap: goTo(after.firstOrNull)),
            if (ref.watch(syncProvider.select((s) => s.credit)) case final credit?)
              CreditLine(credit: credit, alignment: WrapAlignment.center),
          ],
        ),
      ),
    );
  }
}

class _Neighbour extends StatelessWidget {
  const _Neighbour(this.text, {required this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      child: Text(
        text,
        textDirection: directionOf(text),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: context.colors.mutedForeground.withValues(alpha: 0.6),
        ),
      ),
    ),
  );
}
