import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/ui/app_icon.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_button.dart';
import '../developer_info.dart';

class DeveloperCard extends StatelessWidget {
  const DeveloperCard({super.key});

  static void _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: context.colors.page,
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
                AppButton.icon(onPressed: () => _open(link.url), icon: link.icon, tooltip: link.label),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: AppButton(
                  onPressed: () => _open(Developer.sourceCode),
                  icon: AppIcons.code,
                  label: 'Source code',
                  height: 44,
                ),
              ),
              Expanded(
                child: AppButton(
                  onPressed: () => _open(Developer.buyMeACoffee),
                  icon: AppIcons.coffee,
                  label: 'Buy me a coffee',
                  height: 44,
                  colors: (BrandColors.coffee, Colors.black),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
