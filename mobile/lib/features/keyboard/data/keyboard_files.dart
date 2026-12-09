import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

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
  Directory get _theme => Directory('${root.path}/theme');

  Future<KeyboardSettings> readSettings(String deviceLanguage) async {
    try {
      return KeyboardSettings.fromJson(jsonDecode(await _settings.readAsString()), deviceLanguage);
    } on Exception {
      return KeyboardSettings.defaults(deviceLanguage); // Missing or unreadable: the defaults.
    }
  }

  Future<void> writeSettings(KeyboardSettings settings) =>
      _write(_settings, utf8.encode(jsonEncode(settings.toJson())));

  /// Copies a bundled theme for the keyboard. `theme.json` goes last: the keyboard reloads the
  /// theme when that file changes, and by then the image and the sound are in place.
  Future<void> applyStarter(StarterTheme theme) async {
    final source = '${StarterTheme.folder}/${theme.slug}';
    final sound = theme.sound;
    if (sound != null) {
      await _write(
        File('${root.path}/sounds/$sound.wav'),
        await _bytes('${StarterTheme.folder}/sounds/$sound.wav'),
      );
    }
    for (final file in theme.files.where((file) => file != 'theme.json')) {
      await _write(File('${_theme.path}/$file'), await _bytes('$source/$file'));
    }
    await _write(File('${_theme.path}/theme.json'), await _bytes('$source/theme.json'));
    await for (final old in _theme.list()) {
      if (!theme.files.contains(old.uri.pathSegments.last)) await old.delete(recursive: true);
    }
  }

  /// Back to the keyboard's own default theme, which follows the phone's light or dark mode.
  Future<void> resetTheme() async {
    if (await _theme.exists()) await _theme.delete(recursive: true);
  }

  Future<List<int>> _bytes(String asset) async => (await _assets.load(asset)).buffer.asUint8List();

  Future<void> _write(File target, List<int> bytes) async {
    await target.parent.create(recursive: true);
    final temporary = File('${target.path}.tmp');
    await temporary.writeAsBytes(bytes, flush: true);
    await temporary.rename(target.path);
  }
}
