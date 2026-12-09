import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../../../core/storage/files.dart';
import '../../themes/domain/downloaded_theme.dart';
import '../../themes/domain/starter_theme.dart';
import '../domain/keyboard_settings.dart';

/// Files shared with the keyboard (contract in docs/keyboard.md): the app writes, the keyboard
/// reads them again when their modification date changes. Every file is written to a temporary
/// file first, then renamed, so that the keyboard never reads half a file.
class KeyboardFiles {
  KeyboardFiles(this.root, {AssetBundle? assets}) : _assets = assets ?? rootBundle;

  final Directory root;
  final AssetBundle _assets;

  File get _settings => File('${root.path}/settings.json');

  Future<KeyboardSettings> readSettings(String deviceLanguage) async {
    try {
      return KeyboardSettings.fromJson(jsonDecode(await _settings.readAsString()), deviceLanguage);
    } on Exception {
      return KeyboardSettings.defaults(deviceLanguage); // Missing or unreadable: the defaults.
    }
  }

  Future<void> writeSettings(KeyboardSettings settings) =>
      writeAtomically(_settings, utf8.encode(jsonEncode(settings.toJson())));

  /// Copies a theme bundled in the app.
  Future<void> applyStarter(StarterTheme theme) {
    final source = '${StarterTheme.folder}/${theme.slug}';
    final sound = theme.sound;
    return _apply({
      if (sound != null)
        'sounds/$sound.wav': () => _asset('${StarterTheme.folder}/sounds/$sound.wav'),
      for (final file in theme.files) 'theme/$file': () => _asset('$source/$file'),
    });
  }

  /// Copies a theme downloaded from the catalog: its sound and font go to their own folders.
  Future<void> applyDownloaded(DownloadedTheme theme) => _apply({
    for (final file in theme.files)
      file.startsWith('sounds/') || file.startsWith('fonts/') ? file : 'theme/$file': () =>
          File('${theme.directory.path}/$file').readAsBytes(),
  });

  /// Back to the keyboard's own default theme, which follows the phone's light or dark mode and
  /// needs neither sound nor font file: those of the previous theme go too.
  Future<void> resetTheme() async {
    for (final folder in ['theme', 'sounds', 'fonts']) {
      final directory = Directory('${root.path}/$folder');
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  }

  /// [files] maps a path of the shared folder to its content. `theme/theme.json` goes last: the
  /// keyboard reloads the theme when that file changes, and by then the rest is in place. What
  /// the previous theme left (image, sound, font) is removed afterwards.
  Future<void> _apply(Map<String, Future<List<int>> Function()> files) async {
    const config = 'theme/theme.json';
    for (final MapEntry(key: path, value: read) in files.entries) {
      if (path != config) await writeAtomically(File('${root.path}/$path'), await read());
    }
    await writeAtomically(File('${root.path}/$config'), await files[config]!());
    for (final folder in ['theme', 'sounds', 'fonts']) {
      final directory = Directory('${root.path}/$folder');
      if (!await directory.exists()) continue;
      await for (final old in directory.list()) {
        final name = old.uri.pathSegments.where((segment) => segment.isNotEmpty).last;
        if (!files.containsKey('$folder/$name')) await old.delete(recursive: true);
      }
    }
  }

  Future<List<int>> _asset(String asset) async => (await _assets.load(asset)).buffer.asUint8List();
}
