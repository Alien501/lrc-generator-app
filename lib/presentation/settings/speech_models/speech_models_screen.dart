import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/bytes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/search_field.dart';
import '../../../domain/speech/speech_catalog.dart';
import '../../../domain/speech/speech_model.dart';
import '../../common/back_bar.dart';
import '../widgets/settings_section.dart';
import 'speech_models_controller.dart';

/// Which auto-sync languages are on the phone, what they take, and a way to add or remove each.
class SpeechModelsScreen extends ConsumerStatefulWidget {
  const SpeechModelsScreen({super.key});

  static Future<void> show(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SpeechModelsScreen()));

  @override
  ConsumerState<SpeechModelsScreen> createState() => _SpeechModelsScreenState();
}

class _SpeechModelsScreenState extends ConsumerState<SpeechModelsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(speechModelsProvider);
    final languages = speechModels.where((m) => !m.voiceDetection);
    final onPhone = [
      for (final model in speechModels)
        if (state.installed.containsKey(model.file) || state.downloading.containsKey(model.file)) model,
    ];
    final query = _query.trim().toLowerCase();
    final available = [
      for (final model in languages)
        if (!onPhone.contains(model) && model.languages.any((name) => name.toLowerCase().contains(query))) model,
    ];
    final downloadedLanguages = languages.where((m) => state.installed.containsKey(m.file)).length;
    final muted = context.colors.mutedForeground;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const BackBar(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                children: [
                  const Text(
                    'Auto-sync languages',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -0.8),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Auto-sync listens to a song on your phone and times its lyrics. Download the languages you '
                    'listen to; voice detection comes with the first one.',
                    style: TextStyle(fontSize: 14, height: 1.45, color: muted),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '${formatBytes(state.usedBytes)} used · $downloadedLanguages of ${languages.length} downloaded',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  if (onPhone.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    SettingsSection(
                      title: 'On this phone',
                      children: [for (final model in onPhone) _ModelRow(model: model)],
                    ),
                  ],
                  const SizedBox(height: 24),
                  SearchField(hint: 'Search languages', onChanged: (value) => setState(() => _query = value)),
                  const SizedBox(height: 16),
                  if (available.isEmpty)
                    Text('No language to download matches.', style: TextStyle(fontSize: 14, color: muted))
                  else
                    SettingsSection(
                      title: 'Available',
                      children: [for (final model in available) _ModelRow(model: model)],
                    ),
                  const SizedBox(height: 16),
                  Text(
                    'Models: TinyASR by Telegram, Apache 2.0.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelRow extends ConsumerWidget {
  const _ModelRow({required this.model});

  final SpeechModel model;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(speechModelsProvider);
    final controller = ref.read(speechModelsProvider.notifier);
    final colors = context.colors;
    final progress = state.downloading[model.file];
    final installedSize = state.installed[model.file];
    final failed = state.failed[model.file];
    final neededByLanguages =
        model.voiceDetection &&
        state.installed.keys.any((file) => speechModels.any((m) => m.file == file && !m.voiceDetection));

    final details = switch ((progress, installedSize, failed)) {
      (final progress?, _, _) => 'Downloading · ${(progress * 100).round()}%',
      (_, final size?, _) =>
        model.voiceDetection ? 'Needed by every language · ${formatBytes(size)}' : formatBytes(size),
      (_, _, final failed?) => failed,
      _ => formatBytes(model.size),
    };
    final trailing = switch ((progress, installedSize)) {
      (_?, _) => AppButton.icon(
        onPressed: () => controller.cancel(model),
        icon: AppIcons.close,
        tooltip: 'Stop download',
      ),
      (_, _?) => AppButton(
        onPressed: neededByLanguages ? null : () => controller.delete(model),
        label: 'Delete',
        variant: ButtonVariant.ghost,
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      _ => AppButton.icon(onPressed: () => controller.download(model), icon: AppIcons.download, tooltip: 'Download'),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Text(model.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                Text(
                  details,
                  style: TextStyle(
                    fontSize: 13,
                    color: failed != null && progress == null ? colors.destructive : colors.mutedForeground,
                  ),
                ),
                if (progress != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(value: progress, minHeight: 4),
                    ),
                  ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
