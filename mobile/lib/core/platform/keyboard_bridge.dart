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
    required this.hasVibrator,
  });

  /// Folder shared with the keyboard (contract in docs/keyboard.md).
  final String keyboardDirectory;

  /// The app's private folders: kept files (downloaded themes) and re-downloadable ones (images).
  final String filesDirectory;
  final String cacheDirectory;
  final String version;
  final bool hasVibrator;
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

  /// Android's keyboard picker, where the user selects Keyzavia.
  Future<void> showPicker() => _channel.invokeMethod<void>('showPicker');

  Future<PlatformInfo> info() async {
    final info = await _channel.invokeMapMethod<String, Object>('info') ?? const {};
    return PlatformInfo(
      keyboardDirectory: info['directory']! as String,
      filesDirectory: info['files']! as String,
      cacheDirectory: info['cache']! as String,
      version: info['version'] as String? ?? '',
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
}

final keyboardBridgeProvider = Provider<KeyboardBridge>((ref) => const KeyboardBridge());

final platformInfoProvider = Provider<PlatformInfo>(
  (ref) => throw StateError('platformInfoProvider must be overridden in bootstrap()'),
);
