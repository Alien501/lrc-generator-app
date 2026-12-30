import 'package:flutter/material.dart';

import '../../core/ui/app_button.dart';
import '../../core/ui/app_icon.dart';

class BackBar extends StatelessWidget {
  const BackBar({super.key, this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            AppButton.icon(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: AppIcons.arrowBack,
              tooltip: 'Back',
            ),
            const Spacer(),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
