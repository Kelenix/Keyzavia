import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether Android lets the user type with Keyzavia.
class KeyboardStatus {
  const KeyboardStatus({required this.enabled, required this.selected});

  /// Turned on in Android's list of keyboards.
  final bool enabled;

  /// The keyboard currently in use.
  final bool selected;

  bool get ready => enabled && selected;
}

/// Device facts read once at startup.
class PlatformInfo {
  const PlatformInfo({
    required this.keyboardDirectory,
    required this.filesDirectory,
    required this.cacheDirectory,
    required this.version,
    this.osVersion = '',
    required this.hasVibrator,
  });

  /// Folder shared with the keyboard (contract in docs/keyboard.md).
  final String keyboardDirectory;

  /// The app's private folders: kept files (downloaded themes) and re-downloadable ones (images).
  final String filesDirectory;
  final String cacheDirectory;
  final String version;

  /// Android's version, e.g. « 15 », for the activity counters (ADR-053).
  final String osVersion;
  final bool hasVibrator;
}

/// A theme the keyboard draws without it being applied (Studio): its configuration
/// (shared/theme-schema) and the files it uses. Contract of KeyboardPreviewFactory.show (Android).
class PreviewTheme {
  const PreviewTheme({
    required this.config,
    required this.language,
    this.background,
    this.font,
    this.sound,
  });

  final Map<String, Object?> config;

  /// Keyboard language code: its layout and the name on the space bar.
  final String language;
  final String? background;
  final String? font;
  final String? sound;

  Map<String, Object?> toMap() => {
    'theme': jsonEncode(config),
    'background': background,
    'font': font,
    'sound': sound,
    'language': language,
  };

  /// Equal when the keyboard would draw the same thing: the preview is then left as it is.
  @override
  bool operator ==(Object other) =>
      other is PreviewTheme && jsonEncode(toMap()) == jsonEncode(other.toMap());

  @override
  int get hashCode => jsonEncode(toMap()).hashCode;
}

/// The app's side of the bridge to Android (android/app/.../KeyboardChannel.kt).
class KeyboardBridge {
  const KeyboardBridge();

  static const _channel = MethodChannel('keyzavia/keyboard');

  Future<KeyboardStatus> status() async {
    final status = await _channel.invokeMapMethod<String, bool>('status') ?? const {};
    return KeyboardStatus(
      enabled: status['enabled'] ?? false,
      selected: status['selected'] ?? false,
    );
  }

  /// Android's list of keyboards, where only the user can turn Keyzavia on.
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  /// Google Play's page where the user manages the subscription to [product]; false when nothing
  /// can open it.
  Future<bool> openSubscription(String product) async =>
      await _channel.invokeMethod<bool>('openSubscription', {'product': product}) ?? false;

  /// A page of the Keyzavia website (privacy policy) in the browser; false when none can open it.
  Future<bool> openUrl(String url) async =>
      await _channel.invokeMethod<bool>('openUrl', {'url': url}) ?? false;

  /// Android's keyboard picker, where the user selects Keyzavia.
  Future<void> showPicker() => _channel.invokeMethod<void>('showPicker');

  Future<PlatformInfo> info() async {
    final info = await _channel.invokeMapMethod<String, Object>('info') ?? const {};
    return PlatformInfo(
      keyboardDirectory: info['directory']! as String,
      filesDirectory: info['files']! as String,
      cacheDirectory: info['cache']! as String,
      version: info['version'] as String? ?? '',
      osVersion: info['osVersion'] as String? ?? '',
      hasVibrator: info['hasVibrator'] as bool? ?? false,
    );
  }

  /// Bytes still free for the app's files, checked before a download.
  Future<int> freeSpace() async => await _channel.invokeMethod<int>('freeSpace') ?? 0;

  /// For each of [texts], whether the phone's fonts can draw it (emojis newer than them cannot).
  Future<List<bool>> hasGlyphs(List<String> texts) async =>
      await _channel.invokeListMethod<bool>('hasGlyphs', {'texts': texts}) ?? const [];

  /// Plays a key sound once (Sounds screen); false if Android could not read the file.
  Future<bool> playSound(String path) async =>
      await _channel.invokeMethod<bool>('playSound', {'path': path}) ?? false;

  /// Deletes the words the keyboard learned (H13); false if the file could not be deleted.
  Future<bool> forgetLearnedWords() async =>
      await _channel.invokeMethod<bool>('forgetLearnedWords') ?? false;

  /// Notice and license of the keyboard's dictionaries (Apache 2.0), for the About screen.
  Future<String> dictionaryLicense() async =>
      await _channel.invokeMethod<String>('dictionaryLicense') ?? '';

  /// Android's photo picker, which needs no permission. The chosen photo is copied to [out]
  /// (JPEG, upright, at most 2048 pixels long) and stays on the phone. Null if the user chose
  /// nothing; [UnreadablePhoto] if Android cannot read the file.
  Future<Size?> pickPhoto(String out) async {
    final size = await _channel.invokeMapMethod<String, int>('pickPhoto', {'out': out});
    if (size == null) return null;
    if (size.isEmpty) throw const UnreadablePhoto();
    return Size(size['width']!.toDouble(), size['height']!.toDouble());
  }

  /// Writes the [area] of the photo [source] to [out] (JPEG) at [size] pixels.
  Future<bool> cropPhoto(String source, String out, Rect area, Size size) async =>
      await _channel.invokeMethod<bool>('cropPhoto', {
        'source': source,
        'out': out,
        // Edges rounded, not the size: the part never reaches past the photo.
        'left': area.left.round(),
        'top': area.top.round(),
        'width': area.right.round() - area.left.round(),
        'height': area.bottom.round() - area.top.round(),
        'outWidth': size.width.round(),
        'outHeight': size.height.round(),
      }) ??
      false;

  /// Draws [theme] with the keyboard itself to [out]: a PNG 540 pixels wide, like the catalog
  /// thumbnails. False if the keyboard cannot read the theme.
  Future<bool> renderTheme(PreviewTheme theme, String out) async =>
      await _channel.invokeMethod<bool>('renderTheme', {...theme.toMap(), 'out': out}) ?? false;
}

/// A photo Android cannot decode (damaged, or a format the phone does not know).
class UnreadablePhoto implements Exception {
  const UnreadablePhoto();
}

final keyboardBridgeProvider = Provider<KeyboardBridge>((ref) => const KeyboardBridge());

final platformInfoProvider = Provider<PlatformInfo>(
  (ref) => throw StateError('platformInfoProvider must be overridden in bootstrap()'),
);
