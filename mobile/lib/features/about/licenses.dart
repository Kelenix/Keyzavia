import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/platform/keyboard_bridge.dart';

/// Adds to the license page what Flutter cannot list by itself (docs/licenses.md): the fonts
/// bundled in the app or downloaded from the catalog, the emoji data, the keyboard's dictionaries
/// and the Android libraries of the keyboard.
void registerLicenses(KeyboardBridge bridge) {
  LicenseRegistry.addLicense(() async* {
    for (final (name, asset) in [
      ('Inter', 'assets/fonts/Inter-OFL.txt'),
      ('Plus Jakarta Sans', 'assets/fonts/PlusJakartaSans-OFL.txt'),
      ('Comfortaa', 'assets/fonts/Comfortaa-OFL.txt'),
      ('Orbitron', 'assets/fonts/Orbitron-OFL.txt'),
      ('Playfair Display', 'assets/fonts/PlayfairDisplay-OFL.txt'),
      ('Pacifico', 'assets/fonts/Pacifico-OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString(asset));
    }
    yield LicenseEntryWithLineBreaks(
      ['Unicode emoji data (emoji-test.txt, CLDR annotations)'],
      await rootBundle.loadString('assets/emoji/LICENSE.txt'),
    );
    yield LicenseEntryWithLineBreaks(
      ['Keyzavia keyboard dictionaries (AOSP LatinIME)'],
      await bridge.dictionaryLicense(),
    );
    yield const LicenseEntryWithLineBreaks(
      ['AndroidX Core', 'AndroidX CustomView', 'Kotlin Standard Library'],
      'Licensed under the Apache License, Version 2.0. The full text of the license is shown '
      'with the Keyzavia keyboard dictionaries.',
    );
  });
}
