import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../domain/sync/sync_session.dart';
import '../sync_controller.dart';

/// Everything that can be done to the active line, by name. All of it can be undone.
class EditLineSheet extends ConsumerWidget {
  const EditLineSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppMotion.sheetStyle,
    isScrollControlled: true,
    builder: (_) => const EditLineSheet(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final line = ref.watch(syncProvider.select((s) => s.current));
    final sync = ref.read(syncProvider.notifier);
    final timed = line?.words.any((w) => w.time != null) ?? false;

    Widget action(AppIcons icon, String label, VoidCallback onTap, {bool enabled = true}) => _Action(
      icon: icon,
      label: label,
      onTap: enabled
          ? () {
              Navigator.of(context).pop();
              onTap();
            }
          : null,
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                line?.text ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            _Action(
              icon: AppIcons.edit,
              label: 'Edit text…',
              onTap: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                _LineTextSheet.show(navigator.context);
              },
            ),
            action(AppIcons.restartLine, 'Sync this line again', sync.resetCurrentLine, enabled: timed),
            const Divider(),
            action(AppIcons.musicNote, 'Add instrumental below', () => sync.editLine(LineEdit.insertBelow, text: '♪')),
            action(AppIcons.lineAdd, 'Add pause below', () => sync.editLine(LineEdit.insertBelow)),
            action(AppIcons.duplicate, 'Duplicate line', () => sync.editLine(LineEdit.duplicate)),
            const Divider(),
            action(AppIcons.lineRemove, 'Delete line', () => sync.editLine(LineEdit.remove)),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final AppIcons icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          spacing: 14,
          children: [
            AppIcon(icon, color: context.colors.primary),
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LineTextSheet extends ConsumerWidget {
  const _LineTextSheet();

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppMotion.sheetStyle,
    isScrollControlled: true,
    builder: (_) => const _LineTextSheet(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.read(syncProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextFormField(
                initialValue: session.current?.text,
                autofocus: true,
                onChanged: (text) => ref.read(syncProvider.notifier).rename(session.activeLine, text),
                onFieldSubmitted: (_) => Navigator.of(context).pop(),
              ),
            ),
            AppButton(onPressed: () => Navigator.of(context).pop(), label: 'Done'),
          ],
        ),
      ),
    );
  }
}
