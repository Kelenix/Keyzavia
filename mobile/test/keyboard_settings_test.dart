import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/features/keyboard/domain/keyboard_settings.dart';

void main() {
  test("the phone's language comes first, English when it is not supported", () {
    expect(KeyboardSettings.defaults('fr').languages, ['fr', 'en', 'it']);
    expect(KeyboardSettings.defaults('de').languages, ['en', 'fr', 'it']);
  });

  test('reads the example of docs/keyboard.md', () {
    const example = '''
{
  "languages": ["fr", "en"],
  "heightScale": 1.0,
  "sound": { "enabled": false, "volume": 0.5 },
  "vibration": { "enabled": true, "intensity": 0.5 },
  "suggestions": true,
  "autocorrect": true,
  "autoCapitalize": true,
  "doubleSpacePeriod": true,
  "learning": true
}''';
    final settings = KeyboardSettings.fromJson(jsonDecode(example), 'it');
    expect(settings.languages, ['fr', 'en']);
    expect(settings.vibrationIntensity, 0.5);
    expect(jsonDecode(jsonEncode(settings.toJson())), jsonDecode(example));
  });

  test('invalid values keep their defaults, out-of-range values are clamped', () {
    final settings = KeyboardSettings.fromJson({
      'languages': ['de', 42],
      'heightScale': 3,
      'sound': 'loud',
      'vibration': {'intensity': -1},
      'suggestions': 'no',
    }, 'fr');
    expect(settings.languages, ['fr', 'en', 'it']);
    expect(settings.heightScale, KeyboardSettings.maxHeight);
    expect(settings.soundEnabled, isFalse);
    expect(settings.vibrationIntensity, 0);
    expect(settings.suggestions, isTrue);
    expect(KeyboardSettings.fromJson('not an object', 'en').languages.first, 'en');
  });

  test("the theme's vibration intensity is kept until the user picks one", () {
    final json = KeyboardSettings.defaults('en').toJson();
    expect(json['vibration'], {'enabled': true});
  });

  test('the last language cannot be turned off', () {
    final settings = const KeyboardSettings(
      languages: ['fr', 'en'],
    ).withLanguage('fr', enabled: false).withLanguage('en', enabled: false);
    expect(settings.languages, ['en']);
    expect(settings.withLanguage('it', enabled: true).languages, ['en', 'it']);
  });
}
