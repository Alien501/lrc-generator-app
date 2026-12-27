import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../update_controller.dart';

/// The installed version, and a check for a newer one.
class UpdateRow extends ConsumerWidget {
  const UpdateRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final installed = ref.watch(installedVersionProvider).value;
    final status = ref.watch(updateProvider);
    final colors = context.colors;
    final (message, color) = switch (status) {
      UpdateNotChecked() => (null, colors.mutedForeground),
      UpdateChecking() => ('Checking…', colors.mutedForeground),
      UpToDate() => ('You have the latest version.', colors.success),
      UpdateAvailable(:final update) => ('Version ${update.version} is available.', colors.success),
      UpdateCheckFailed() => ('Could not check. Try again later.', colors.destructive),
    };

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  installed == null ? 'LRC Generator' : 'Version $installed',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                if (message != null) Text(message, style: TextStyle(fontSize: 12, color: color)),
              ],
            ),
          ),
          if (status case UpdateAvailable(:final update))
            AppButton(
              onPressed: () => launchUrl(update.download, mode: LaunchMode.externalApplication),
              label: 'Download',
              height: 32,
            )
          else
            AppButton(
              onPressed: status is UpdateChecking ? null : ref.read(updateProvider.notifier).check,
              label: 'Check for updates',
              variant: ButtonVariant.secondary,
              height: 32,
            ),
        ],
      ),
    );
  }
}
