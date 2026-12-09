import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/keyboard_bridge.dart';
import '../data/keyboard_files.dart';
import '../domain/keyboard_favorites.dart';
import '../domain/keyboard_settings.dart';

final keyboardFilesProvider = Provider<KeyboardFiles>(
  (ref) => KeyboardFiles(Directory(ref.watch(platformInfoProvider).keyboardDirectory)),
);

/// Whether Keyzavia is enabled and selected. The user changes that in Android's own screens,
/// so it is checked again each time the app comes back to the foreground.
class KeyboardStatusNotifier extends AsyncNotifier<KeyboardStatus> {
  @override
  Future<KeyboardStatus> build() {
    final listener = AppLifecycleListener(onResume: refresh);
    ref.onDispose(listener.dispose);
    return ref.read(keyboardBridgeProvider).status();
  }

  Future<void> refresh() async {
    final status = await ref.read(keyboardBridgeProvider).status();
    if (ref.mounted) state = AsyncData(status);
  }
}

final keyboardStatusProvider = AsyncNotifierProvider<KeyboardStatusNotifier, KeyboardStatus>(
  KeyboardStatusNotifier.new,
);

class KeyboardSettingsNotifier extends AsyncNotifier<KeyboardSettings> {
  Future<void> _saving = Future.value();

  @override
  Future<KeyboardSettings> build() => ref
      .watch(keyboardFilesProvider)
      .readSettings(WidgetsBinding.instance.platformDispatcher.locale.languageCode);

  /// Applies [edit] at once on screen (once the settings are read), then writes the file the
  /// keyboard reads. Writes happen one after the other, so the last change always wins.
  Future<void> change(KeyboardSettings Function(KeyboardSettings current) edit) async {
    final next = edit(state.value ?? await future);
    state = AsyncData(next);
    final files = ref.read(keyboardFilesProvider);
    await (_saving = _saving.catchError((Object _) {}).then((_) => files.writeSettings(next)));
  }

  /// Deletes the learned words (H13).
  Future<bool> forgetLearnedWords() => ref.read(keyboardBridgeProvider).forgetLearnedWords();
}

final keyboardSettingsProvider = AsyncNotifierProvider<KeyboardSettingsNotifier, KeyboardSettings>(
  KeyboardSettingsNotifier.new,
);

/// Emoji and sticker favorites, chosen in the app and shown by the keyboard.
class KeyboardFavoritesNotifier extends AsyncNotifier<KeyboardFavorites> {
  @override
  Future<KeyboardFavorites> build() => ref.watch(keyboardFilesProvider).readFavorites();

  Future<void> change(KeyboardFavorites Function(KeyboardFavorites current) edit) async {
    final next = edit(await future);
    state = AsyncData(next);
    await ref.read(keyboardFilesProvider).writeFavorites(next);
  }
}

final keyboardFavoritesProvider =
    AsyncNotifierProvider<KeyboardFavoritesNotifier, KeyboardFavorites>(
      KeyboardFavoritesNotifier.new,
    );
