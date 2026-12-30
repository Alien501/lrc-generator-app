import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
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

    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              AppIcon(icon, color: colors.foreground, size: 22),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    Text(description, style: TextStyle(fontSize: 13, height: 1.35, color: colors.mutedForeground)),
                  ],
                ),
              ),
              Text(
                switch (isGranted) {
                  true => 'Allowed',
                  false => 'Not allowed',
                  null => '…',
                },
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isGranted == false ? colors.destructive : colors.success,
                ),
              ),
            ],
          ),
          if (isGranted == true)
            AppButton(onPressed: onManage, label: 'Manage in system settings', variant: ButtonVariant.raised)
          else if (isGranted == false)
            AppButton(onPressed: onGrant, label: 'Allow access'),
        ],
      ),
    );
  }
}
