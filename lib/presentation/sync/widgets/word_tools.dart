import 'package:flutter/material.dart';

import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../domain/entities/song.dart';
import '../../preview/preview_screen.dart';
import '../auto_sync/auto_sync_sheet.dart';
import 'edit_line_sheet.dart';
import 'voice_button.dart';

/// The occasional tools for word by word, kept small above the main control.
class WordTools extends StatelessWidget {
  const WordTools({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    Widget tool(AppIcons icon, String label, VoidCallback onPressed) => AppButton(
      onPressed: onPressed,
      icon: icon,
      label: label,
      variant: ButtonVariant.ghost,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );

    // One row, unless a long name or a large text size needs two.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      children: [
        for (final tool in [
          const VoiceButton(variant: ButtonVariant.ghost, empty: 'Singer'),
          tool(AppIcons.autoSync, 'Auto-sync', () => AutoSyncSheet.show(context)),
          tool(AppIcons.edit, 'Edit', () => EditLineSheet.show(context)),
          tool(AppIcons.preview, 'Preview', () => PreviewScreen.show(context, song)),
        ])
          IntrinsicWidth(child: tool),
      ],
    );
  }
}
