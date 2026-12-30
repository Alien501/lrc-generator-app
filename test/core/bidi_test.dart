import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lrc_generator/core/text/bidi.dart';

void main() {
  test('takes the direction of the first letter', () {
    expect(directionOf('Is this the real life?'), TextDirection.ltr);
    expect(directionOf('كل شيء سيكون على ما يرام'), TextDirection.rtl);
    expect(directionOf('♪ 12 שלום'), TextDirection.rtl);
    expect(directionOf('உன்னை நான் காதலிக்கிறேன்'), TextDirection.ltr);
    expect(directionOf('♪'), TextDirection.ltr);
  });
}
