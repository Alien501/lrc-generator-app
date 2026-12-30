import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';

class AccessPrompt extends StatelessWidget {
  const AccessPrompt({super.key, required this.denied, required this.onAllow, required this.onPick});

  final bool denied;
  final VoidCallback onAllow;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          AppIcon(AppIcons.fileMusic, color: context.colors.primary, size: 56),
          const SizedBox(height: 24),
          const Text(
            'Let LRC Generator see your music',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5, height: 1.15),
          ),
          const SizedBox(height: 12),
          Text(
            'To list your songs, find their lyrics and save new ones next to them, the app needs access '
            'to your files. Your music stays on your phone.',
            style: TextStyle(color: muted, fontSize: 15, height: 1.45),
          ),
          if (denied) ...[
            const SizedBox(height: 12),
            Text(
              'Access was not granted. Turn on "All files access" for LRC Generator in Settings, then come back.',
              style: TextStyle(color: context.colors.destructive, fontSize: 14, height: 1.4),
            ),
          ],
          const Spacer(),
          AppButton(onPressed: onAllow, label: denied ? 'Try again' : 'Allow access', height: 52),
          const SizedBox(height: 8),
          AppButton(onPressed: onPick, label: 'Just open one song', variant: ButtonVariant.ghost, height: 48),
        ],
      ),
    );
  }
}
