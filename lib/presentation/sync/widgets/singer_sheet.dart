import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../domain/entities/singer.dart';
import '../sync_controller.dart';

/// Who sings a line, and whether it is a background vocal. Singers can be renamed here;
/// TTML export writes them as agents, the way Apple Music and Better Lyrics show duets.
class SingerSheet extends ConsumerWidget {
  const SingerSheet({super.key, required this.lineIndex});

  final int lineIndex;

  static Future<void> show(BuildContext context, int lineIndex) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppMotion.sheetStyle,
    isScrollControlled: true,
    builder: (_) => SingerSheet(lineIndex: lineIndex),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(syncProvider);
    if (lineIndex < 0 || lineIndex >= session.lines.length) return const SizedBox.shrink();
    final line = session.lines[lineIndex];
    final sync = ref.read(syncProvider.notifier);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            const Text('Voice', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text(
              line.text.isEmpty ? '(empty line)' : line.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: context.colors.mutedForeground),
            ),
            const SizedBox(height: 8),
            _Choice(label: 'No singer', selected: line.singer == null, onTap: () => sync.tagSinger(lineIndex, null)),
            for (final singer in session.singers)
              _Choice(
                label: singer.name,
                selected: line.singer == singer.id,
                onTap: () => sync.tagSinger(lineIndex, singer.id),
                onRename: () => _rename(context, singer, sync),
              ),
            const Divider(),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Background vocal', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: Text(
                'Shown smaller, behind the main line',
                style: TextStyle(fontSize: 12, color: context.colors.mutedForeground),
              ),
              value: line.isBackground,
              onChanged: (_) => sync.toggleBackground(lineIndex),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, Singer singer, SyncController sync) async {
    final controller = TextEditingController(text: singer.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename singer'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          AppButton(onPressed: () => Navigator.pop(context), label: 'Cancel', variant: ButtonVariant.ghost),
          AppButton(onPressed: () => Navigator.pop(context, controller.text.trim()), label: 'Save'),
        ],
      ),
    );
    controller.dispose();
    if (name != null && name.isNotEmpty) sync.renameSinger(singer.id, name);
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.selected, required this.onTap, this.onRename});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onRename;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          spacing: 10,
          children: [
            AppIcon(
              selected ? AppIcons.check : AppIcons.circle,
              color: selected ? context.colors.primary : context.colors.mutedForeground,
              size: 20,
            ),
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            ),
            if (onRename != null)
              AppButton.icon(
                onPressed: onRename,
                icon: AppIcons.edit,
                variant: ButtonVariant.ghost,
                height: 32,
                tooltip: 'Rename',
              ),
          ],
        ),
      ),
    );
  }
}
