import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_icon.dart';

/// A state with nothing to show yet: what is going on, and what to do about it.
class NowPlayingMessage extends StatelessWidget {
  const NowPlayingMessage({super.key, required this.icon, required this.title, required this.text, this.action});

  final AppIcons icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AppIcon(icon, size: 48, color: context.colors.foreground),
        ),
        const SizedBox(height: 20),
        Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.4)),
        const SizedBox(height: 10),
        Text(text, style: TextStyle(fontSize: 15, height: 1.45, color: context.colors.mutedForeground)),
        if (action case final action?) ...[const SizedBox(height: 28), action],
      ],
    ),
  );
}
