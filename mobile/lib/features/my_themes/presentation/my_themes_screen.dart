import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/section_header.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/presentation/catalog_widgets.dart';
import '../../content/domain/downloaded_content.dart';
import '../../themes/application/theme_providers.dart';
import '../../themes/domain/starter_theme.dart';
import '../../themes/presentation/starter_theme_grid.dart';
import '../../themes/presentation/theme_tile.dart';

/// My themes and Favorites (INTAKE §11): the themes on the phone, usable offline, and the
/// catalog themes marked with a heart. Themes created in the Studio join them with Inc-7.
class MyThemesScreen extends StatelessWidget {
  const MyThemesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.navMyThemes),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.onMyPhone),
              Tab(text: l10n.favorites),
            ],
          ),
        ),
        body: const TabBarView(children: [_OnPhone(), _Favorites()]),
      ),
    );
  }
}

/// Shows a message for the outcome of [action].
Future<void> _run(BuildContext context, Future<void> Function() action, String done) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    await action();
    message = done;
  } on Exception {
    message = l10n.errorGeneric;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class _OnPhone extends ConsumerWidget {
  const _OnPhone();

  Future<void> _delete(BuildContext context, WidgetRef ref, DownloadedContent theme) async {
    final l10n = AppLocalizations.of(context);
    final name = theme.name.of(Localizations.localeOf(context).languageCode);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.deleteThemeConfirm(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.delete)),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _run(
      context,
      () => ref.read(appliedThemeProvider.notifier).delete(theme),
      l10n.themeDeleted,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final applied = ref.watch(appliedThemeProvider);
    final downloaded = ref.watch(downloadedThemesProvider).value ?? const [];
    final notifier = ref.read(appliedThemeProvider.notifier);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        SectionHeader(l10n.downloadedThemes),
        if (downloaded.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.downloadedEmpty),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => context.go(Routes.explore),
                  icon: const Icon(Icons.explore_rounded),
                  label: Text(l10n.navExplore),
                ),
              ],
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 16,
                  children: [
                    for (final theme in downloaded)
                      SizedBox(
                        width: width,
                        child: ThemeTile(
                          label: theme.name.of(language),
                          selected: applied == theme.slug,
                          preview: Image.file(
                            theme.thumbnail,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stack) => const ColoredBox(
                              color: Colors.black12,
                              child: Icon(Icons.palette_rounded),
                            ),
                          ),
                          onTap: () => _run(
                            context,
                            () => notifier.applyDownloaded(theme),
                            l10n.themeApplied,
                          ),
                          onDelete: () => _delete(context, ref, theme),
                          deleteTooltip: l10n.delete,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              l10n.storageUsed(
                formatSize(l10n, downloaded.fold(0, (sum, theme) => sum + theme.sizeBytes)),
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
        SectionHeader(l10n.includedThemes),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StarterThemeGrid(
            selected: applied,
            onSelected: (StarterTheme? theme) =>
                _run(context, () => notifier.apply(theme), l10n.themeApplied),
          ),
        ),
      ],
    );
  }
}

class _Favorites extends ConsumerWidget {
  const _Favorites();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(catalogProvider).value?.catalog;
    final themes = catalog?.themesOf(ref.watch(favoritesProvider).toList().reversed) ?? const [];
    if (themes.isEmpty) {
      return EmptyState(
        icon: Icons.favorite_border_rounded,
        title: l10n.favoritesEmpty,
        message: l10n.favoritesEmptyHint,
      );
    }
    return CustomScrollView(
      slivers: [
        const SliverPadding(padding: EdgeInsets.only(top: 16)),
        CatalogThemeGrid(themes),
        const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
      ],
    );
  }
}
