import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'preferences.dart';

/// A random id of this installation, made once (H3): no hardware identifier. It names the
/// installation in the activity counters and the consented statistics (ADR-053); a deletion of
/// the account's data replaces it ([renew]).
class InstallationNotifier extends Notifier<String> {
  static const _key = 'device.installation';

  @override
  String build() {
    final preferences = ref.watch(preferencesProvider);
    final saved = preferences.getString(_key);
    if (saved != null) return saved;
    final id = _uuid();
    preferences.setString(_key, id);
    return id;
  }

  Future<void> renew() async {
    final id = _uuid();
    await ref.read(preferencesProvider).setString(_key, id);
    state = id;
  }

  /// A version 4 UUID from the secure random generator.
  static String _uuid() {
    final random = Random.secure();
    final bytes = [for (var i = 0; i < 16; i++) random.nextInt(256)];
    bytes[6] = bytes[6] & 0x0f | 0x40;
    bytes[8] = bytes[8] & 0x3f | 0x80;
    final hex = [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')].join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

final installationProvider = NotifierProvider<InstallationNotifier, String>(
  InstallationNotifier.new,
);
