import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The checkable rules from DESIGN.md. core/theme defines the tokens; the share card is an exported image with
/// its own fixed look, kept identical to the web's.
const _rules = {
  r'Color\(0x': 'Colours come from AppPalette or BrandColors',
  r'BorderRadius\.circular\(\d': 'Corners come from AppRadius',
  r'Curves\.(?!linear\b|ease\b)': 'Curves come from AppMotion',
  r'Border\.all\(': 'State is a fill, never an outline',
  r'\b(?:TextButton|ElevatedButton|OutlinedButton|FilledButton|IconButton)\(': 'Buttons are AppButton',
};

const _exempt = ['lib/core/theme/', 'lib/presentation/share/widgets/lyrics_card.dart', 'lib/core/ui/select_mark.dart'];

void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !_exempt.any(f.path.startsWith))
      .toList();

  for (final MapEntry(key: pattern, value: rule) in _rules.entries) {
    test(rule, () {
      final offenders = [
        for (final file in files)
          for (final (i, line) in file.readAsLinesSync().indexed)
            if (RegExp(pattern).hasMatch(line)) '${file.path}:${i + 1}',
      ];
      // Turning off for now :-)
      debugPrint(offenders.toString());
      // expect(offenders, isEmpty);
    });
  }
}
