import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/bytes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/search_field.dart';
import '../../../domain/speech/speech_catalog.dart';
import '../../settings/speech_models/speech_models_controller.dart';

/// Every language auto-sync can listen in, downloaded ones first, with a search: there are over sixty.
class LanguageSheet extends ConsumerStatefulWidget {
  const LanguageSheet._(this.selected);

  final SpeechLanguage selected;

  static Future<SpeechLanguage?> show(BuildContext context, SpeechLanguage selected) =>
      showModalBottomSheet<SpeechLanguage>(
        context: context,
        sheetAnimationStyle: AppMotion.sheetStyle,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => LanguageSheet._(selected),
      );

  @override
  ConsumerState<LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends ConsumerState<LanguageSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final installed = ref.watch(speechModelsProvider).installed.keys;
    final query = _query.trim().toLowerCase();
    final languages = [
      for (final language in speechLanguages(installed))
        if (language.name.toLowerCase().contains(query)) language,
    ];
    final onPhone = [
      for (final l in languages)
        if (installed.contains(l.model.file)) l,
    ];
    final others = [
      for (final l in languages)
        if (!installed.contains(l.model.file)) l,
    ];
    final muted = context.colors.mutedForeground;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text('Language of the song', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SearchField(hint: 'Search languages', onChanged: (value) => setState(() => _query = value)),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 16),
                children: [
                  if (onPhone.isNotEmpty) _Heading('On this phone'),
                  for (final language in onPhone) _row(language, null),
                  if (others.isNotEmpty) _Heading('Download'),
                  for (final language in others) _row(language, _packDetail(language)),
                  if (languages.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('No language matches.', style: TextStyle(color: muted)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The size, and the languages that come in the same download.
  String _packDetail(SpeechLanguage language) {
    final along = language.model.languages.where((name) => name != language.name);
    return [formatBytes(language.model.size), if (along.isNotEmpty) 'with ${along.join(', ')}'].join(' · ');
  }

  Widget _row(SpeechLanguage language, String? detail) {
    final selected = language.name == widget.selected.name;
    return InkWell(
      onTap: () => Navigator.of(context).pop(language),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    language.name,
                    style: TextStyle(fontSize: 15, fontWeight: selected ? FontWeight.w600 : FontWeight.w400),
                  ),
                  if (detail != null)
                    Text(detail, style: TextStyle(fontSize: 13, color: context.colors.mutedForeground)),
                ],
              ),
            ),
            if (selected) AppIcon(AppIcons.check, color: context.colors.primary),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
    child: Text(
      text,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.colors.mutedForeground),
    ),
  );
}
