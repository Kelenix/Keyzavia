import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/keyboard_bridge.dart';
import '../../catalog/domain/catalog.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../domain/downloaded_content.dart';
import 'content_providers.dart';

/// Fonts and key sounds chosen for the keyboard on their own (screens Fonts and Sounds). Null
/// goes back to the theme's own font or sound.
class KeyboardContent {
  KeyboardContent(this.ref);

  final Ref ref;

  Future<void> useFont(CatalogFont? font) async {
    if (font != null && !font.isBundled && !await _install(font, 'fonts/${font.slug}.ttf')) return;
    await ref
        .read(keyboardSettingsProvider.notifier)
        .change((settings) => settings.copyWith(keyFont: () => font?.slug));
  }

  /// Choosing a sound also turns key sounds on: that is what the user asked for.
  Future<void> useSound(CatalogSound? sound) async {
    if (sound != null && !await _install(sound, 'sounds/${sound.slug}.wav')) return;
    await ref
        .read(keyboardSettingsProvider.notifier)
        .change(
          (settings) => settings.copyWith(
            soundId: () => sound?.slug,
            soundEnabled: sound == null ? null : true,
          ),
        );
  }

  /// Plays [sound] once, downloading it first if needed.
  Future<void> preview(CatalogSound sound) async {
    final copy = await _copyOf(sound);
    if (copy != null) await ref.read(keyboardBridgeProvider).playSound(_file(copy).path);
  }

  /// Frees the space of a downloaded font, sound or sticker pack; a font or sound in use is
  /// replaced by the theme's own first.
  Future<void> delete(DownloadedContent item) async {
    final settings = await ref.read(keyboardSettingsProvider.future);
    if (item.kind == ContentKind.font && settings.keyFont == item.slug) await useFont(null);
    if (item.kind == ContentKind.sound && settings.soundId == item.slug) await useSound(null);
    await ref.read(downloadsProvider(item.kind).notifier).delete(item);
  }

  /// Copies the downloaded file to the keyboard's folder; false if a download is under way.
  Future<bool> _install(Downloadable item, String path) async {
    final copy = await _copyOf(item);
    if (copy == null) return false;
    await ref.read(keyboardFilesProvider).install(path, _file(copy));
    return true;
  }

  Future<DownloadedContent?> _copyOf(Downloadable item) async {
    final downloads = ref.read(downloadsProvider(item.kind).notifier);
    return await downloads.find(item.slug) ?? await downloads.download(item);
  }

  /// A font or a sound is a single file, named after its slug (content-download).
  File _file(DownloadedContent copy) => File('${copy.directory.path}/${copy.files.single}');
}

final keyboardContentProvider = Provider<KeyboardContent>(KeyboardContent.new);
