import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../developer.dart';

/// Port of the web About card: who made it, how to reach them, source code and a coffee.
class DeveloperCard extends StatelessWidget {
  const DeveloperCard({super.key});

  static void _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: context.colors.secondary,
                child: Text(
                  Developer.initials,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.colors.primary),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(Developer.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text(Developer.tagline, style: TextStyle(fontSize: 12, color: context.colors.mutedForeground)),
                  ],
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final link in Developer.links)
                AppButton.icon(
                  onPressed: () => _open(link.url),
                  icon: link.icon,
                  variant: ButtonVariant.ghost,
                  tooltip: link.label,
                ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: AppButton(
                  onPressed: () => _open(Developer.sourceCode),
                  icon: AppIcons.code,
                  label: 'Source Code',
                  height: 40,
                ),
              ),
              Expanded(child: _CoffeeButton(onPressed: () => _open(Developer.buyMeACoffee))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Buy Me a Coffee's yellow, drawn locally instead of loading their image button.
class _CoffeeButton extends StatelessWidget {
  const _CoffeeButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFDD00),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: const BorderSide(color: Colors.black),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: const SizedBox(
          height: 40,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              AppIcon(AppIcons.coffee, color: Colors.black, size: 18),
              Text(
                'Buy me a coffee',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
