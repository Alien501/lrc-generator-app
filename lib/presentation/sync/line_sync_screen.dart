import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_motion.dart';
import '../../core/ui/app_icon.dart';
import '../../core/ui/app_button.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/song.dart';
import '../common/credit_line.dart';
import 'auto_sync/auto_sync_sheet.dart';
import 'sync_controller.dart';
import 'widgets/line_tools.dart';
import 'widgets/lyric_card.dart';
import 'widgets/sync_bottom_bar.dart';
import 'widgets/sync_editor_bar.dart';

/// Tap ↓ as each line starts. Every line is listed with its timestamp, which can be nudged.
class LineSyncScreen extends ConsumerStatefulWidget {
  const LineSyncScreen({super.key, required this.song});

  final Song song;

  @override
  ConsumerState<LineSyncScreen> createState() => _LineSyncScreenState();
}

class _LineSyncScreenState extends ConsumerState<LineSyncScreen> {
  final _cardKeys = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(syncProvider.notifier).setMode(SyncMode.line));
  }

  void _scrollTo(int index) {
    final context = _cardKeys[index]?.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(context, alignment: 0.5, duration: AppMotion.standard, curve: AppMotion.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(syncProvider.select((s) => s.lines));
    final active = ref.watch(syncProvider.select((s) => s.activeLine));
    final editing = ref.watch(syncProvider.select((s) => s.editingLine));
    final credit = ref.watch(syncProvider.select((s) => s.credit));

    ref.listen(syncProvider.select((s) => s.activeLine), (_, index) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(index));
    });

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SyncEditorBar(song: widget.song),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 48),
                child: Column(
                  spacing: 4,
                  children: [
                    for (var i = 0; i < lines.length; i++)
                      LyricCard(
                        key: _cardKeys.putIfAbsent(i, GlobalKey.new),
                        index: i,
                        line: lines[i],
                        isActive: i == active,
                        isEditing: i == editing,
                      ),
                    if (credit != null) CreditLine(credit: credit, alignment: WrapAlignment.center),
                  ],
                ),
              ),
            ),
            SyncBottomBar(
              tools: LineTools(song: widget.song),
              controls: const _LineControls(),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineControls extends ConsumerWidget {
  const _LineControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final atStart = ref.watch(syncProvider.select((s) => s.activeLine < 0));
    final hasText = ref.watch(syncProvider.select((s) => s.hasText));
    final sync = ref.read(syncProvider.notifier);

    return Row(
      spacing: 10,
      children: [
        // Before the first line there is nothing to go back to, so the place goes to timing the whole song at once.
        if (atStart && hasText)
          AppButton(
            onPressed: () => AutoSyncSheet.show(context),
            icon: AppIcons.autoSync,
            label: 'Auto-sync',
            variant: ButtonVariant.secondary,
            height: 52,
            tooltip: 'Time every line by listening to the song',
          )
        else
          AppButton(
            onPressed: atStart ? null : sync.previous,
            icon: AppIcons.chevronUp,
            variant: ButtonVariant.secondary,
            height: 52,
            tooltip: 'Back one line',
          ),
        Expanded(
          child: AppButton(
            onPressed: sync.next,
            icon: AppIcons.chevronDown,
            label: atStart ? 'Start' : 'Next line',
            height: 52,
            tooltip: 'Next line starts now',
          ),
        ),
      ],
    );
  }
}
