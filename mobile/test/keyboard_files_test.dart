import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/features/catalog/domain/catalog.dart';
import 'package:keyzavia/features/content/domain/downloaded_content.dart';
import 'package:keyzavia/features/keyboard/data/keyboard_files.dart';
import 'package:keyzavia/features/keyboard/domain/keyboard_favorites.dart';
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

  List<String> folder(String name) => Directory('${root.path}/$name').existsSync()
      ? (Directory('${root.path}/$name').listSync().map((f) => f.uri.pathSegments.last).toList()
          ..sort())
      : [];
  List<String> themeFolder() => folder('theme');

  /// A catalog theme saved in a temporary folder, with its sound and font.
  Future<DownloadedContent> downloadedTheme() async {
    final source = await Directory.systemTemp.createTemp('downloaded');
    addTearDown(() => source.delete(recursive: true));
    final names = ['theme.json', 'background.png', 'sounds/bubble.wav', 'fonts/comfortaa.ttf'];
    for (final name in names) {
      File('${source.path}/$name')
        ..createSync(recursive: true)
        ..writeAsStringSync(name);
    }
    File('${source.path}/theme.json').writeAsStringSync(
      jsonEncode({
        'text': {'font': 'comfortaa'},
        'sound': {'id': 'bubble'},
      }),
    );
    return DownloadedContent(
      kind: ContentKind.theme,
      id: 't1',
      slug: 'kawaii-stars',
      name: const LocalizedText({'en': 'Kawaii Stars'}),
      version: 1,
      files: names,
      sizeBytes: 4,
      directory: source,
    );
  }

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

  test('a downloaded theme brings its own sound and font, removed with it', () async {
    await files.applyStarter(themes.firstWhere((t) => t.slug == 'sakura-breeze'));
    await files.applyDownloaded(await downloadedTheme());
    expect(themeFolder(), ['background.png', 'theme.json']);
    expect(folder('sounds'), ['bubble.wav']); // The bundled theme's sound is gone.
    expect(folder('fonts'), ['comfortaa.ttf']);

    // Back to the keyboard's default: nothing of the theme stays in the shared folder.
    await files.resetTheme();
    expect([...themeFolder(), ...folder('sounds'), ...folder('fonts')], isEmpty);
  });

  test('a font or sound chosen on its own stays when the theme changes', () async {
    final source = File('${root.parent.path}/${root.uri.pathSegments.last}-font.ttf');
    source.writeAsStringSync('font');
    addTearDown(source.deleteSync);
    await files.install('fonts/orbitron.ttf', source);
    await files.install('sounds/crystal.wav', source);
    await files.writeSettings(
      const KeyboardSettings(languages: ['fr'], keyFont: 'orbitron', soundId: 'crystal'),
    );
    final saved = jsonDecode(File('${root.path}/settings.json').readAsStringSync()) as Map;
    expect(saved['keyFont'], 'orbitron');
    expect(saved['sound'], containsPair('id', 'crystal'));

    await files.applyDownloaded(await downloadedTheme());
    await files.resetTheme();
    expect(folder('fonts'), ['orbitron.ttf']);
    expect(folder('sounds'), ['crystal.wav']);

    // Back to the theme's own: the chosen files go.
    await files.writeSettings(const KeyboardSettings(languages: ['fr']));
    expect([...folder('fonts'), ...folder('sounds')], isEmpty);
  });

  test('favorites are written whole, most recent first, and survive a damaged file', () async {
    expect((await files.readFavorites()).emojis, isEmpty);
    final favorites = const KeyboardFavorites()
        .toggleEmoji('😀')
        .toggleEmoji('🎉')
        .toggleSticker('keyzavia-moods/happy');
    await files.writeFavorites(favorites);
    final read = await files.readFavorites();
    expect(read.emojis, ['🎉', '😀']);
    expect(read.stickers, ['keyzavia-moods/happy']);
    expect(read.toggleEmoji('😀').emojis, ['🎉']);

    File('${root.path}/favorites.json').writeAsStringSync('{"emojis": [1, "😀"], "stickers": 3}');
    final damaged = await files.readFavorites();
    expect(damaged.emojis, ['😀']);
    expect(damaged.stickers, isEmpty);
  });
}
