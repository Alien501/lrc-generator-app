import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/app_icon.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/button_group.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/song.dart';
import '../fetch/widgets/credit_line.dart';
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
    Scrollable.ensureVisible(
      context,
      alignment: 0.5,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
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
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 48),
                child: Column(
                  spacing: 6,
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
              controls: const Center(child: _LineControls()),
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
    final sync = ref.read(syncProvider.notifier);

    return ButtonGroup(
      children: [
        AppButton(
          onPressed: atStart ? null : sync.previous,
          icon: AppIcons.chevronUp,
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 52),
          tooltip: 'Back one line',
        ),
        AppButton(
          onPressed: sync.next,
          icon: AppIcons.chevronDown,
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 52),
          tooltip: 'Next line starts now',
        ),
      ],
    );
  }
}
