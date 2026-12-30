import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ui/app_button.dart';
import '../../core/ui/app_icon.dart';
import 'batch_controller.dart';
import 'widgets/batch_progress.dart';

/// How a batch is going: the songs that need a decision first, then every other song.
/// Songs are picked in the library; this screen can be left while it runs.
class BatchScreen extends ConsumerWidget {
  const BatchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idle = ref.watch(batchProvider.select((b) => b.phase == BatchPhase.idle));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  AppButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: AppIcons.arrowBack,
                    tooltip: 'Back',
                  ),
                ],
              ),
            ),
            Expanded(
              child: idle
                  ? Center(
                      child: Text(
                        'Pick songs in the library to find their lyrics.',
                        style: TextStyle(color: context.colors.mutedForeground),
                      ),
                    )
                  : const BatchProgress(),
            ),
          ],
        ),
      ),
    );
  }
}
