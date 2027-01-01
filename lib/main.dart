import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Geist', 'Geist Mono'], await rootBundle.loadString('assets/fonts/OFL.txt'));
    yield LicenseEntryWithLineBreaks(['TinyASR'], await rootBundle.loadString('native/speech/tinyasr/LICENSE'));
    // Unchanged from crates.io; its source is at https://github.com/pdeljanov/Symphonia.
    yield LicenseEntryWithLineBreaks([
      'Symphonia',
    ], await rootBundle.loadString('native/speech/licenses/symphonia-MPL-2.0.txt'));
  });
  runApp(const ProviderScope(child: LrcGeneratorApp()));
}
