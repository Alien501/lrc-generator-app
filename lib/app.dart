import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'domain/entities/appearance.dart';
import 'presentation/library/library_screen.dart';
import 'presentation/settings/settings_controller.dart';

class LrcGeneratorApp extends ConsumerWidget {
  const LrcGeneratorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(settingsProvider.select((s) => s.value?.appearance)) ?? Appearance.system;

    return MaterialApp(
      title: 'LRC Generator',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: switch (appearance) {
        Appearance.system => ThemeMode.system,
        Appearance.light => ThemeMode.light,
        Appearance.dark => ThemeMode.dark,
      },
      home: const LibraryScreen(),
    );
  }
}
