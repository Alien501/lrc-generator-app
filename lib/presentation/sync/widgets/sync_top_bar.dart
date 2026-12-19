import 'package:flutter/material.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../domain/entities/song.dart';
import '../../save/save_sheet.dart';

/// Port of the web `TopBarV2`: back, song name, save.
class SyncTopBar extends StatelessWidget {
  const SyncTopBar({super.key, required this.song, this.showSave = true});

  final Song song;
  final bool showSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.colors.card,
        border: Border(bottom: BorderSide(color: context.colors.border)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Row(
        spacing: 8,
        children: [
          AppButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: AppIcons.arrowBack,
            label: 'Back',
            variant: ButtonVariant.secondary,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                Text(
                  song.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: context.colors.mutedForeground),
                ),
              ],
            ),
          ),
          if (showSave)
            AppButton(onPressed: () => SaveSheet.show(context, song), icon: AppIcons.download, label: 'Save')
          else
            const SizedBox(width: 80),
        ],
      ),
    );
  }
}
