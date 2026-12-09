import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/platform/keyboard_bridge.dart';
import '../../../core/storage/preferences.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../data/theme_downloader.dart';
import '../domain/downloaded_theme.dart';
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

  Future<void> applyDownloaded(DownloadedTheme theme) async {
    await ref.read(keyboardFilesProvider).applyDownloaded(theme);
    await ref.read(preferencesProvider).setString(_key, theme.slug);
    state = theme.slug;
  }
}

final appliedThemeProvider = NotifierProvider<AppliedThemeNotifier, String?>(
  AppliedThemeNotifier.new,
);

final themeDownloaderProvider = Provider<ThemeDownloader>(
  (ref) => ThemeDownloader(
    backend: ref.watch(backendProvider),
    root: Directory('${ref.watch(platformInfoProvider).filesDirectory}/themes'),
    images: ref.watch(catalogImagesProvider),
    freeSpace: ref.watch(keyboardBridgeProvider).freeSpace,
  ),
);

/// Progress (0 to 1) of the downloads under way, by theme slug.
class DownloadProgressNotifier extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() => const {};

  /// False if [slug] is already downloading.
  bool start(String slug) {
    if (state.containsKey(slug)) return false;
    state = {...state, slug: 0};
    return true;
  }

  /// Redraws at most once per percent.
  void update(String slug, double progress) {
    if (progress - (state[slug] ?? 0) >= 0.01) state = {...state, slug: progress};
  }

  void finish(String slug) => state = {...state}..remove(slug);
}

final downloadProgressProvider = NotifierProvider<DownloadProgressNotifier, Map<String, double>>(
  DownloadProgressNotifier.new,
);

/// Catalog themes saved on the phone, most recent first (My themes).
class DownloadedThemesNotifier extends AsyncNotifier<List<DownloadedTheme>> {
  @override
  Future<List<DownloadedTheme>> build() => ref.watch(themeDownloaderProvider).installed();

  /// Applies [theme] at once, downloading it first if the phone has no current copy (INTAKE §8.2).
  /// Themes bundled in the app are kept up to date with the app itself.
  Future<void> use(CatalogTheme theme) async {
    final applied = ref.read(appliedThemeProvider.notifier);
    final downloaded = (await future).where((t) => t.slug == theme.slug).firstOrNull;
    if (downloaded != null && downloaded.version >= theme.version) {
      return applied.applyDownloaded(downloaded);
    }
    final bundled = (await ref.read(
      starterThemesProvider.future,
    )).where((t) => t.slug == theme.slug).firstOrNull;
    if (downloaded == null && bundled != null) return applied.apply(bundled);

    final progress = ref.read(downloadProgressProvider.notifier);
    if (!progress.start(theme.slug)) return;
    try {
      final fresh = await ref
          .read(themeDownloaderProvider)
          .download(theme, onProgress: (value) => progress.update(theme.slug, value));
      state = AsyncData([fresh, ...(await future).where((t) => t.slug != theme.slug)]);
      await applied.applyDownloaded(fresh);
    } finally {
      progress.finish(theme.slug);
    }
  }

  /// Frees the space of a downloaded theme; the keyboard goes back to its default if it was in use.
  Future<void> delete(DownloadedTheme theme) async {
    if (ref.read(appliedThemeProvider) == theme.slug) {
      await ref.read(appliedThemeProvider.notifier).apply(null);
    }
    await ref.read(themeDownloaderProvider).delete(theme);
    state = AsyncData([...(await future).where((t) => t.slug != theme.slug)]);
  }
}

final downloadedThemesProvider =
    AsyncNotifierProvider<DownloadedThemesNotifier, List<DownloadedTheme>>(
      DownloadedThemesNotifier.new,
    );

/// What the main button of a theme's page does.
enum ThemeAction { download, downloading, update, apply, applied, locked }

/// The state of a catalog theme on this phone.
final themeActionProvider = Provider.autoDispose.family<(ThemeAction, double?), CatalogTheme>((
  ref,
  theme,
) {
  final progress = ref.watch(downloadProgressProvider.select((all) => all[theme.slug]));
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
