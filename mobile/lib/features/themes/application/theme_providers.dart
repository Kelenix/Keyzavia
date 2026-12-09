import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../domain/starter_theme.dart';

final starterThemesProvider = FutureProvider<List<StarterTheme>>(
  (ref) async => StarterTheme.parseAll(
    await rootBundle.loadString('${StarterTheme.folder}/starter-themes.json'),
  ),
);

/// Slug of the theme the keyboard shows; null for the keyboard's own default, which follows the
/// phone's light or dark mode.
class AppliedThemeNotifier extends Notifier<String?> {
  static const _key = 'theme.applied';

  @override
  String? build() => ref.watch(preferencesProvider).getString(_key);

  Future<void> apply(StarterTheme? theme) async {
    final files = ref.read(keyboardFilesProvider);
    final preferences = ref.read(preferencesProvider);
    if (theme == null) {
      await files.resetTheme();
      await preferences.remove(_key);
    } else {
      await files.applyStarter(theme);
      await preferences.setString(_key, theme.slug);
    }
    state = theme?.slug;
  }
}

final appliedThemeProvider = NotifierProvider<AppliedThemeNotifier, String?>(
  AppliedThemeNotifier.new,
);
