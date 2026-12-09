import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/features/catalog/domain/catalog.dart';
import 'package:keyzavia/features/content/application/content_providers.dart';
import 'package:keyzavia/features/content/application/keyboard_content.dart';
import 'package:keyzavia/features/keyboard/application/keyboard_providers.dart';

import 'support/app_harness.dart';
import 'support/catalog_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final catalog = testCatalog();
  late FakeKeyboardBridge bridge;
  late FakeKeyboardFiles files;
  late FakeContentDownloader downloader;
  late ProviderContainer container;

  setUp(() {
    bridge = FakeKeyboardBridge();
    files = FakeKeyboardFiles();
    downloader = FakeContentDownloader();
    container = ProviderContainer(
      overrides: [
        keyboardBridgeProvider.overrideWithValue(bridge),
        keyboardFilesProvider.overrideWithValue(files),
        contentDownloaderProvider.overrideWithValue(downloader),
      ],
    );
  });

  tearDown(() => container.dispose());

  KeyboardContent content() => container.read(keyboardContentProvider);
  CatalogFont font(String slug) => catalog.fonts.firstWhere((font) => font.slug == slug);

  test('a font is downloaded once, given to the keyboard and named in the settings', () async {
    await content().useFont(font('comfortaa'));
    expect(files.installed, ['fonts/comfortaa.ttf']);
    expect(files.saved!.keyFont, 'comfortaa');

    await content().useFont(font('inter')); // Bundled with the app: nothing to download.
    expect(files.saved!.keyFont, 'inter');
    await content().useFont(font('comfortaa'));
    expect(downloader.of(ContentKind.font), hasLength(1));

    await content().useFont(null); // Back to the theme's own font.
    expect(files.saved!.keyFont, isNull);
  });

  test('a sound is heard before it is chosen, and choosing it turns key sounds on', () async {
    final bubble = catalog.sounds.first;
    await content().preview(bubble);
    expect(bridge.played, ['unused/bubble/bubble.wav']);

    await content().useSound(bubble);
    expect(files.installed, ['sounds/bubble.wav']);
    expect((files.saved!.soundId, files.saved!.soundEnabled), ('bubble', true));

    // Deleting the sound in use goes back to the theme's sound, sounds stay on.
    final copy = downloader.of(ContentKind.sound).single;
    await content().delete(copy);
    expect((files.saved!.soundId, files.saved!.soundEnabled), (null, true));
    expect(downloader.of(ContentKind.sound), isEmpty);
  });

  test('favorites are saved for the keyboard', () async {
    final favorites = container.read(keyboardFavoritesProvider.notifier);
    await favorites.change((current) => current.toggleEmoji('😀'));
    await favorites.change((current) => current.toggleSticker('keyzavia-moods/happy'));
    expect(files.favorites.emojis, ['😀']);
    expect(files.favorites.stickers, ['keyzavia-moods/happy']);
  });
}
