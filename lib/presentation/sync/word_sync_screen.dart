import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/app_icon.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_card.dart';
import '../../domain/entities/lyric_line.dart';
import '../../domain/entities/song.dart';
import '../fetch/widgets/credit_line.dart';
import 'sync_controller.dart';
import 'widgets/sync_bottom_bar.dart';
import 'widgets/sync_top_bar.dart';
import 'widgets/tracked_line.dart';
import 'widgets/word_sync_controls.dart';

/// Slide through the line, or hold a button for each word, in time with the singing.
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SyncTopBar(song: widget.song),
            const Expanded(child: _ActiveLine()),
            SyncBottomBar(song: widget.song, controls: const WordSyncControls()),
          ],
        ),
      ),
    );
  }
}

class _ActiveLine extends ConsumerWidget {
  const _ActiveLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(syncProvider.select((s) => s.lines));
    final active = ref.watch(syncProvider.select((s) => s.activeLine));
    final tracker = ref.watch(syncProvider.select((s) => s.tracker));
    final sync = ref.read(syncProvider.notifier);
    if (active < 0 || active >= lines.length) return const SizedBox.shrink();

    String textAt(int i) => i >= 0 && i < lines.length ? lines[i].text : '';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            _Neighbour(textAt(active - 1)),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton.icon(
                    onPressed: active == 0 ? null : () => sync.moveLine(-1),
                    icon: AppIcons.chevronUp,
                    variant: ButtonVariant.ghost,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: TrackedLine(line: lines[active], tracker: tracker),
                  ),
                  AppButton.icon(
                    onPressed: active == lines.length - 1 ? null : () => sync.moveLine(1),
                    icon: AppIcons.chevronDown,
                    variant: ButtonVariant.ghost,
                  ),
                ],
              ),
            ),
            _Neighbour(textAt(active + 1)),
            if (ref.watch(syncProvider.select((s) => s.credit)) case final credit?)
              CreditLine(credit: credit, alignment: WrapAlignment.center),
          ],
        ),
      ),
    );
  }
}

class _Neighbour extends StatelessWidget {
  const _Neighbour(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 28),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: context.colors.mutedForeground.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}
