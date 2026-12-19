import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_badge.dart';
import '../../../core/ui/app_button.dart';
import '../../../core/ui/app_icon.dart';

/// One permission: what it is for, whether it is granted, and a button to grant it
/// or, once granted, to manage (revoke) it in system settings.
class PermissionTile extends StatelessWidget {
  const PermissionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.onGrant,
    required this.onManage,
  });

  final AppIcons icon;
  final String title;
  final String description;
  final AsyncValue<bool> granted;
  final VoidCallback onGrant;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final isGranted = granted.value;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          AppIcon(icon, color: context.colors.primary, size: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    switch (isGranted) {
                      true => AppBadge(label: 'Allowed', color: context.colors.success),
                      false => AppBadge(label: 'Not allowed', color: context.colors.destructive),
                      null => AppBadge(label: '…', color: context.colors.mutedForeground),
                    },
                  ],
                ),
                Text(description, style: TextStyle(fontSize: 13, height: 1.4, color: context.colors.mutedForeground)),
                const SizedBox(height: 2),
                if (isGranted == true)
                  AppButton(
                    onPressed: onManage,
                    label: 'Manage in system settings',
                    variant: ButtonVariant.outline,
                    height: 32,
                  )
                else if (isGranted == false)
                  AppButton(onPressed: onGrant, label: 'Allow access', height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
