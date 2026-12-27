import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_icon.dart';
import 'batch_controller.dart';
import 'widgets/batch_progress.dart';
import 'widgets/choose_songs.dart';

/// Lyrics for many songs at once: choose, download, then look over the unsure ones.
class BatchScreen extends ConsumerWidget {
  const BatchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choosing = ref.watch(batchProvider.select((b) => b.phase == BatchPhase.choose));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: context.colors.card,
                border: Border(bottom: BorderSide(color: context.colors.border)),
              ),
              child: Row(
                spacing: 10,
                children: [
                  AppButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: AppIcons.arrowBack,
                    tooltip: 'Back',
                  ),
                  const Expanded(
                    child: Text('Batch download', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            Expanded(child: choosing ? const ChooseSongs() : const BatchProgress()),
          ],
        ),
      ),
    );
  }
}
