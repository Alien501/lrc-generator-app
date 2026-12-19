import 'package:flutter/material.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_card.dart';

class AccessPrompt extends StatelessWidget {
  const AccessPrompt({super.key, required this.denied, required this.onAllow, required this.onPick});

  final bool denied;
  final VoidCallback onAllow;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              AppIcon(AppIcons.fileMusic, color: context.colors.primary, size: 28),
              const Text(
                'Let LRC Generator see your music',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              Text(
                'To list your songs, find their .lrc files and save new ones next to them, '
                'the app needs access to your files. Your music stays on your phone.',
                style: TextStyle(color: context.colors.mutedForeground, fontSize: 14, height: 1.4),
              ),
              if (denied)
                Text(
                  'Access was not granted. Turn on "All files access" for LRC Generator in Settings, then come back.',
                  style: TextStyle(color: context.colors.destructive, fontSize: 13, height: 1.4),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  AppButton(onPressed: onPick, label: 'Pick one song', variant: ButtonVariant.outline),
                  AppButton(onPressed: onAllow, label: denied ? 'Try again' : 'Allow access'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
