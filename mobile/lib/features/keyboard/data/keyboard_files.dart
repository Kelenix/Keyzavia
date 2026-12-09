import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../../../core/storage/files.dart';
import '../../content/domain/downloaded_content.dart';
import '../../themes/domain/starter_theme.dart';
import '../domain/keyboard_favorites.dart';
import '../domain/keyboard_settings.dart';

/// Files shared with the keyboard (contract in docs/keyboard.md): the app writes, the keyboard
/// reads them again when their modification date changes. Every file is written to a temporary
/// file first, then renamed, so that the keyboard never reads half a file.
class KeyboardFiles {
  KeyboardFiles(this.root, {AssetBundle? assets}) : _assets = assets ?? rootBundle;

  final Directory root;
  final AssetBundle _assets;

  File get _settings => File('${root.path}/settings.json');
  File get _favorites => File('${root.path}/favorites.json');
  File get _theme => File('${root.path}/theme/theme.json');

  Future<KeyboardSettings> readSettings(String deviceLanguage) async {
    try {
      return KeyboardSettings.fromJson(jsonDecode(await _settings.readAsString()), deviceLanguage);
    } on Exception {
      return KeyboardSettings.defaults(deviceLanguage); // Missing or unreadable: the defaults.
    }
  }

  /// Also removes the font or sound the settings no longer use.
  Future<void> writeSettings(KeyboardSettings settings) async {
    await writeAtomically(_settings, utf8.encode(jsonEncode(settings.toJson())));
    await _tidy();
  }

  Future<KeyboardFavorites> readFavorites() async {
    try {
      return KeyboardFavorites.fromJson(jsonDecode(await _favorites.readAsString()));
    } on Exception {
      return const KeyboardFavorites(); // Missing or unreadable: none.
    }
  }

  Future<void> writeFavorites(KeyboardFavorites favorites) =>
      writeAtomically(_favorites, utf8.encode(jsonEncode(favorites.toJson())));

  /// Puts a downloaded font or key sound where the keyboard reads it: [path] is
  /// `fonts/<slug>.ttf` or `sounds/<id>.wav`, then named in the settings.
  Future<void> install(String path, File source) async =>
      writeAtomically(File('${root.path}/$path'), await source.readAsBytes());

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
  Future<void> applyDownloaded(DownloadedContent theme) => _apply({
    for (final file in theme.files)
      file.startsWith('sounds/') || file.startsWith('fonts/') ? file : 'theme/$file': () =>
          File('${theme.directory.path}/$file').readAsBytes(),
  });

  /// Copies a theme made in the Studio: its [config] and the [files] it uses (background, font,
  /// sound), by their path in the shared folder.
  Future<void> applyStudio(Map<String, Object?> config, Map<String, File> files) => _apply({
    for (final MapEntry(key: path, value: file) in files.entries) path: file.readAsBytes,
    'theme/theme.json': () async => utf8.encode(jsonEncode(config)),
  });

  /// Back to the keyboard's own default theme, which follows the phone's light or dark mode and
  /// needs neither sound nor font file: those of the previous theme go too.
  Future<void> resetTheme() async {
    final theme = Directory('${root.path}/theme');
    if (await theme.exists()) await theme.delete(recursive: true);
    await _tidy();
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
    await _keepOnly('theme', files.keys.toSet());
    await _tidy();
  }

  /// Removes the fonts and sounds that neither the theme nor the settings use any more.
  Future<void> _tidy() async {
    Object? theme;
    try {
      theme = jsonDecode(await _theme.readAsString());
    } on Exception {
      theme = null; // No theme, or one the keyboard cannot read either: it uses none of them.
    }
    final settings = await readSettings('en');
    final used = {
      if (theme case {'text': {'font': final String font}}) 'fonts/$font.ttf',
      if (theme case {'sound': {'id': final String id}}) 'sounds/$id.wav',
      if (settings.keyFont case final font?) 'fonts/$font.ttf',
      if (settings.soundId case final id?) 'sounds/$id.wav',
    };
    await _keepOnly('fonts', used);
    await _keepOnly('sounds', used);
  }

  /// Deletes what [folder] holds beyond the paths in [keep].
  Future<void> _keepOnly(String folder, Set<String> keep) async {
    final directory = Directory('${root.path}/$folder');
    if (!await directory.exists()) return;
    await for (final entry in directory.list()) {
      final name = entry.uri.pathSegments.where((segment) => segment.isNotEmpty).last;
      if (!keep.contains('$folder/$name')) await entry.delete(recursive: true);
    }
  }

  Future<List<int>> _asset(String asset) async => (await _assets.load(asset)).buffer.asUint8List();
}
