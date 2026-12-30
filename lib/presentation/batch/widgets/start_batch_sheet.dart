import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/toggle_chips.dart';
import '../../../domain/batch/batch_output.dart';
import '../../../domain/entities/song.dart';
import '../../library/library_controller.dart';
import '../batch_controller.dart';
import '../batch_screen.dart';

/// Where and how to save, for the songs picked in the library. Starting opens the progress.
class StartBatchSheet extends ConsumerWidget {
  const StartBatchSheet._(this.songs);

  final List<Song> songs;

  /// True when a run was started.
  static Future<bool> show(BuildContext context, List<Song> songs) async =>
      await showModalBottomSheet<bool>(
        context: context,
        sheetAnimationStyle: AppMotion.sheetStyle,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => StartBatchSheet._(songs),
      ) ??
      false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(batchProvider);
    final batch = ref.read(batchProvider.notifier);
    final library = ref.watch(libraryProvider).value;
    final replacing = library is Songs ? songs.where((s) => library.statusOf(s)?.exists ?? false).length : 0;
    final busy = state.phase == BatchPhase.running || state.phase == BatchPhase.paused;
    final muted = TextStyle(fontSize: 13, height: 1.4, color: context.colors.mutedForeground);
    const label = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
    final count = '${songs.length} ${songs.length == 1 ? 'song' : 'songs'}';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Find lyrics for $count', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Sure matches are saved by themselves. For the rest, you pick.', style: muted),
            const SizedBox(height: 20),
            const Text('Save', style: label),
            const SizedBox(height: 8),
            ToggleChips(
              values: BatchDestination.values,
              selected: state.destination,
              labelOf: (d) => d.label,
              padding: EdgeInsets.zero,
              onSelected: batch.setDestination,
            ),
            const SizedBox(height: 16),
            const Text('Format', style: label),
            const SizedBox(height: 8),
            ToggleChips(
              values: [
                for (final format in BatchFormat.values)
                  if (format != BatchFormat.ttml || state.destination == BatchDestination.file) format,
              ],
              selected: state.format,
              labelOf: (f) => f.label,
              padding: EdgeInsets.zero,
              onSelected: batch.setFormat,
            ),
            const SizedBox(height: 8),
            Text(state.format.about, style: muted),
            if (replacing > 0) ...[
              const SizedBox(height: 12),
              Text(
                '$replacing already ${replacing == 1 ? 'has' : 'have'} lyrics, which may be replaced.',
                style: TextStyle(fontSize: 13, color: context.colors.warning),
              ),
            ],
            const SizedBox(height: 20),
            AppButton(
              onPressed: busy
                  ? null
                  : () {
                      batch.start(songs);
                      Navigator.of(context)
                        ..pop(true)
                        ..push(MaterialPageRoute<void>(builder: (_) => const BatchScreen()));
                    },
              label: busy ? 'Another search is still running' : 'Find lyrics',
              height: 50,
            ),
          ],
        ),
      ),
    );
  }
}
