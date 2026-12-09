import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import '../../catalog/domain/catalog.dart';
import '../../content/application/content_providers.dart';
import '../../content/domain/downloaded_content.dart';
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

  Future<void> applyDownloaded(DownloadedContent theme) async {
    await ref.read(keyboardFilesProvider).applyDownloaded(theme);
    await ref.read(preferencesProvider).setString(_key, theme.slug);
    state = theme.slug;
  }

  /// Applies a theme made in the Studio, saved as [key] (studio_providers.dart gathers its files).
  Future<void> applyStudio(String key, Map<String, Object?> config, Map<String, File> files) async {
    await ref.read(keyboardFilesProvider).applyStudio(config, files);
    await ref.read(preferencesProvider).setString(_key, key);
    state = key;
  }

  /// Applies [theme] at once, downloading it first if the phone has no current copy (INTAKE §8.2).
  /// Themes bundled in the app are kept up to date with the app itself.
  Future<void> use(CatalogTheme theme) async {
    final downloads = ref.read(downloadedThemesProvider.notifier);
    final downloaded = await downloads.find(theme.slug);
    if (downloaded != null && downloaded.version >= theme.version) {
      return applyDownloaded(downloaded);
    }
    final bundled = (await ref.read(
      starterThemesProvider.future,
    )).where((t) => t.slug == theme.slug).firstOrNull;
    if (downloaded == null && bundled != null) return apply(bundled);
    if (await downloads.download(theme) case final fresh?) await applyDownloaded(fresh);
  }

  /// Frees the space of a downloaded theme; the keyboard goes back to its default if it was in use.
  Future<void> delete(DownloadedContent theme) async {
    if (state == theme.slug) await apply(null);
    await ref.read(downloadedThemesProvider.notifier).delete(theme);
  }
}

final appliedThemeProvider = NotifierProvider<AppliedThemeNotifier, String?>(
  AppliedThemeNotifier.new,
);

/// Catalog themes saved on the phone, most recent first (My themes).
final downloadedThemesProvider = downloadsProvider(ContentKind.theme);

/// What the main button of a theme's page does.
enum ThemeAction { download, downloading, update, apply, applied, locked }

/// The state of a catalog theme on this phone.
final themeActionProvider = Provider.autoDispose.family<(ThemeAction, double?), CatalogTheme>((
  ref,
  theme,
) {
  final progress = ref.watch(downloadProgressProvider.select((all) => all[progressKey(theme)]));
  if (progress != null) return (ThemeAction.downloading, progress);
  final downloaded = ref
      .watch(downloadedThemesProvider)
      .value
      ?.where((t) => t.slug == theme.slug)
      .firstOrNull;
  final bundled = ref.watch(starterThemesProvider).value?.any((t) => t.slug == theme.slug) ?? false;
  final applied = ref.watch(appliedThemeProvider) == theme.slug;
  final action = switch ((downloaded, bundled)) {
    (final copy?, _) when copy.version < theme.version => ThemeAction.update,
    (_?, _) || (null, true) => applied ? ThemeAction.applied : ThemeAction.apply,
    _ when theme.isFree => ThemeAction.download,
    _ => ThemeAction.locked,
  };
  return (action, null);
});
