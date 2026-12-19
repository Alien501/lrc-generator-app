import 'package:flutter/material.dart';

import '../../../core/ui/toggle_chips.dart';
import '../../../domain/entities/lyrics_filter.dart';

class LyricsFilterBar extends StatelessWidget {
  const LyricsFilterBar({super.key, required this.selected, required this.onSelected});

  final LyricsFilter selected;
  final ValueChanged<LyricsFilter> onSelected;

  @override
  Widget build(BuildContext context) =>
      ToggleChips(values: LyricsFilter.values, selected: selected, labelOf: (f) => f.label, onSelected: onSelected);
}
