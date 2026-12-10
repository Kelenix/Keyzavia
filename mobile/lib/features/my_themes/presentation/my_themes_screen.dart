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
import '../../content/presentation/content_widgets.dart';
import '../../studio/application/studio_providers.dart';
import '../../studio/presentation/studio_screen.dart';
import '../../themes/application/theme_providers.dart';
import '../../themes/domain/starter_theme.dart';
import '../../themes/presentation/starter_theme_grid.dart';
import '../../themes/presentation/theme_tile.dart';

/// My themes and Favorites (INTAKE §11): the themes on the phone, usable offline (made in the
/// Studio, downloaded, included), and the catalog themes marked with a heart.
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
class _OnPhone extends ConsumerWidget {
  const _OnPhone();

  Future<void> _delete(BuildContext context, WidgetRef ref, DownloadedContent theme) async {
    final l10n = AppLocalizations.of(context);
    final name = theme.name.of(Localizations.localeOf(context).languageCode);
    if (!await confirmDelete(context, l10n.deleteThemeConfirm(name)) || !context.mounted) return;
    await runContentAction(
      context,
      () => ref.read(appliedThemeProvider.notifier).delete(theme),
      done: l10n.themeDeleted,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final applied = ref.watch(appliedThemeProvider);
    final downloaded = ref.watch(downloadedThemesProvider).value ?? const [];
    final notifier = ref.read(appliedThemeProvider.notifier);
    final created = ref.watch(studioThemesProvider).value ?? const [];
    return ListView(
      padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        if (created.isNotEmpty) ...[
          SectionHeader(l10n.studioMyCreations),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StudioThemeGrid(
              created,
              onTap: (theme) => runContentAction(
                context,
                () => ref.read(studioThemesProvider.notifier).apply(theme),
                done: l10n.themeApplied,
              ),
            ),
          ),
        ],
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
                          onTap: () => runContentAction(
                            context,
                            () => notifier.applyDownloaded(theme),
                            done: l10n.themeApplied,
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
                runContentAction(context, () => notifier.apply(theme), done: l10n.themeApplied),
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
        SliverPadding(padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }
}
