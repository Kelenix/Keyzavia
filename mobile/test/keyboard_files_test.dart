import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/features/keyboard/data/keyboard_files.dart';
import 'package:keyzavia/features/keyboard/domain/keyboard_settings.dart';
import 'package:keyzavia/features/themes/domain/starter_theme.dart';

/// Real files in a temporary folder, with the real bundled themes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late KeyboardFiles files;
  late List<StarterTheme> themes;

  setUpAll(() async {
    themes = StarterTheme.parseAll(
      await rootBundle.loadString('${StarterTheme.folder}/starter-themes.json'),
    );
  });

  setUp(() async {
    root = await Directory.systemTemp.createTemp('keyboard');
    files = KeyboardFiles(root);
  });

  tearDown(() => root.delete(recursive: true));

  List<String> themeFolder() =>
      Directory('${root.path}/theme').listSync().map((f) => f.uri.pathSegments.last).toList()
        ..sort();

  test('settings are written whole and read back', () async {
    expect((await files.readSettings('it')).languages.first, 'it'); // No file yet: the defaults.

    await files.writeSettings(const KeyboardSettings(languages: ['fr'], heightScale: 1.2));
    expect(jsonDecode(File('${root.path}/settings.json').readAsStringSync())['heightScale'], 1.2);
    expect((await files.readSettings('en')).languages, ['fr']);
    expect(File('${root.path}/settings.json.tmp').existsSync(), isFalse);

    File('${root.path}/settings.json').writeAsStringSync('{broken');
    expect((await files.readSettings('en')).languages.first, 'en');
  });

  test(
    'a bundled theme is copied with its image and sound, and replaces the previous one',
    () async {
      expect(
        themes.map((t) => t.slug),
        containsAll([StarterTheme.lightDefault, StarterTheme.darkDefault]),
      );
      final sakura = themes.firstWhere((t) => t.slug == 'sakura-breeze');
      final graphite = themes.firstWhere((t) => t.slug == StarterTheme.darkDefault);

      await files.applyStarter(sakura);
      expect(themeFolder(), ['background.png', 'theme.json', 'thumbnail.png']);
      final theme = jsonDecode(File('${root.path}/theme/theme.json').readAsStringSync()) as Map;
      expect((theme['background'] as Map)['image'], 'background.png');
      expect(File('${root.path}/sounds/${sakura.sound}.wav').existsSync(), isTrue);

      await files.applyStarter(graphite);
      expect(themeFolder(), ['theme.json', 'thumbnail.png']); // The old image is gone.

      await files.resetTheme();
      expect(Directory('${root.path}/theme').existsSync(), isFalse);
    },
  );
}
