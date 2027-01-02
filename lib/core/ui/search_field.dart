import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_icon.dart';

/// A text field with the search glass, filtering a list as you type.
class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    onChanged: onChanged,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: AppIcon(AppIcons.search, color: context.colors.mutedForeground, size: 18),
      ),
      prefixIconConstraints: const BoxConstraints(),
    ),
  );
}
