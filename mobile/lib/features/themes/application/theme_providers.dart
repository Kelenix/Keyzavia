import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';
import '../../billing/application/billing_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../content/application/content_providers.dart';
import '../../content/domain/downloaded_content.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../../statistics/application/statistics.dart';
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

  /// The free theme to go back to when the right to the theme in use ends (ADR-044); the
  /// keyboard keeps its files in `fallback/`.
  static const _fallbackKey = 'theme.fallback';

  @override
  String? build() => ref.watch(preferencesProvider).getString(_key);

  Future<void> apply(StarterTheme? theme) async {
    final files = ref.read(keyboardFilesProvider);
    if (theme == null) {
      await files.resetTheme();
    } else {
      await files.applyStarter(theme);
    }
    await _remember(theme?.slug, free: true);
  }

  /// Refused (EntitlementRequired) once the right to a premium theme has ended.
  Future<void> applyDownloaded(DownloadedContent theme) async {
    final rights = ref.read(rightsProvider);
    if (!rights.allows(theme.kind, theme.slug, theme.access, DateTime.now())) {
      throw const EntitlementRequired();
    }
    await ref.read(keyboardFilesProvider).applyDownloaded(theme);
    await _remember(theme.slug, free: theme.access == ContentAccess.free);
    _record(theme.id);
  }

  /// Back to the free theme used before the one whose right has ended; returns its slug (null:
  /// the keyboard's own default).
  Future<String?> restoreFree() async {
    final preferences = ref.read(preferencesProvider);
    final fallback = preferences.getString(_fallbackKey);
    final restored = await ref.read(keyboardFilesProvider).restoreFallback();
    await _remember(restored ? fallback : null, free: true);
    return restored ? fallback : null;
  }

  /// When the right to the theme in use has ended (a rewarded video's day, Keyzavia Plus), the
  /// keyboard has already gone back to the free theme by itself (ADR-044, ADR-048): the app
  /// follows, and returns the theme that ended so that the user is told (§12.3, §13).
  Future<DownloadedContent?> enforceRights() async {
    final slug = state;
    if (slug == null) return null;
    final copy = await ref.read(downloadedThemesProvider.notifier).find(slug);
    final rights = ref.read(rightsProvider);
    if (copy == null || rights.allows(copy.kind, copy.slug, copy.access, DateTime.now())) {
      return null;
    }
    await restoreFree();
    return copy;
  }

  /// Saves the theme in use; a theme needing a right keeps the free one it replaces.
  Future<void> _remember(String? slug, {required bool free}) async {
    final preferences = ref.read(preferencesProvider);
    if (free) {
      await preferences.remove(_fallbackKey);
    } else if (!preferences.containsKey(_fallbackKey) && state != null) {
      await preferences.setString(_fallbackKey, state!);
    }
    if (slug == null) {
      await preferences.remove(_key);
    } else {
      await preferences.setString(_key, slug);
    }
    state = slug;
  }

  /// Applies a theme made in the Studio, saved as [key] (studio_providers.dart gathers its files).
  Future<void> applyStudio(String key, Map<String, Object?> config, Map<String, File> files) async {
    await ref.read(keyboardFilesProvider).applyStudio(config, files);
    await _remember(key, free: true);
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
    if (downloaded == null && bundled != null) {
      await apply(bundled);
      return _record(theme.id);
    }
    if (await downloads.download(theme) case final fresh?) await applyDownloaded(fresh);
  }

  /// A catalog theme applied by the user: its popularity, if they agreed to statistics (ADR-053).
  void _record(String themeId) => ref.read(statisticsProvider).record('theme_applied', {
    'theme_id': themeId,
    'source': 'catalog',
  });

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
  // A premium theme stays locked without a right, even once downloaded (a video's day is over).
  final allowed = bundled || ref.watch(rightsProvider).allowsItem(theme, DateTime.now());
  final action = switch ((downloaded, bundled)) {
    _ when !allowed => ThemeAction.locked,
    (final copy?, _) when copy.version < theme.version => ThemeAction.update,
    (_?, _) || (null, true) => applied ? ThemeAction.applied : ThemeAction.apply,
    _ => ThemeAction.download,
  };
  return (action, null);
});
