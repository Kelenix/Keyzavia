import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/keyboard_bridge.dart';
import '../../billing/application/billing_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../keyboard/application/keyboard_providers.dart';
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

  /// When the right to the font or the sound chosen for the keys has ended (Keyzavia Plus over),
  /// they go back to the theme's own: the keyboard does not check them itself (ADR-048). Returns
  /// whether one of them was reset.
  Future<bool> enforceRights() async {
    final settings = await ref.read(keyboardSettingsProvider.future);
    final rights = ref.read(rightsProvider);
    final now = DateTime.now();
    Future<bool> ended(ContentKind kind, String? slug) async {
      if (slug == null) return false;
      final copy = await ref.read(downloadsProvider(kind).notifier).find(slug);
      return copy != null && !rights.allows(kind, slug, copy.access, now);
    }

    final font = await ended(ContentKind.font, settings.keyFont);
    final sound = await ended(ContentKind.sound, settings.soundId);
    if (font) await useFont(null);
    if (sound) await useSound(null);
    return font || sound;
  }

  /// Plays [sound] once, downloading it first if needed.
  Future<void> preview(CatalogSound sound) async {
    final file = await fileOf(sound);
    if (file != null) await ref.read(keyboardBridgeProvider).playSound(file.path);
  }

  /// The file of a downloaded font or sound, downloading it first if [download]. Null when it is
  /// not on the phone, or while a download of it is under way.
  Future<File?> fileOf(Downloadable item, {bool download = true}) async {
    final downloads = ref.read(downloadsProvider(item.kind).notifier);
    final copy =
        await downloads.find(item.slug) ?? (download ? await downloads.download(item) : null);
    // A font or a sound is a single file, named after its slug (content-download).
    return copy == null ? null : File('${copy.directory.path}/${copy.files.single}');
  }

  /// Copies the downloaded file to the keyboard's folder; false if a download is under way.
  Future<bool> _install(Downloadable item, String path) async {
    final file = await fileOf(item);
    if (file == null) return false;
    await ref.read(keyboardFilesProvider).install(path, file);
    return true;
  }
}

final keyboardContentProvider = Provider<KeyboardContent>(KeyboardContent.new);
