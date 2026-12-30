import 'package:flutter/widgets.dart';

final _letter = RegExp(r'\p{L}', unicode: true);
final _rightToLeft = RegExp(r'[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');

/// Like HTML's `dir="auto"`: the direction of the first letter, so Arabic and Hebrew lines read right to left.
TextDirection directionOf(String text) {
  final first = _letter.firstMatch(text)?.group(0);
  return first != null && _rightToLeft.hasMatch(first) ? TextDirection.rtl : TextDirection.ltr;
}
