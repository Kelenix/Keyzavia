import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/kz_wordmark.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/presentation/catalog_widgets.dart';
import '../../content/presentation/content_links.dart';
import '../../inbox/application/inbox_providers.dart';
import '../../keyboard/application/keyboard_providers.dart';

/// Home (INTAKE §11): search, emojis, stickers, fonts and sounds, collections, popular
/// categories, trending, new, free and premium themes, a shortcut to the Studio, and Keyzavia Plus.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Opens Explorer with [query].
  static void explore(BuildContext context, WidgetRef ref, ThemeQuery query) {
    ref.read(themeQueryProvider.notifier).set(query);
    context.go(Routes.explore);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Set-up skipped at onboarding ("Later"): remind it until Keyzavia is the keyboard in use.
    final ready = ref.watch(keyboardStatusProvider).value?.ready ?? true;
    final catalog = ref.watch(catalogProvider);
    return Scaffold(
      appBar: AppBar(
        title: const KzWordmark(),
        actions: [
          IconButton(
            tooltip: l10n.inboxTitle,
            onPressed: () => context.push(Routes.inbox),
            icon: Badge(
              isLabelVisible: ref.watch(inboxUnreadProvider),
              smallSize: 8,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          IconButton(
            tooltip: l10n.plusTitle,
            onPressed: () => context.push(Routes.premium),
            icon: Icon(Icons.workspace_premium_rounded, color: context.brand.premium),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: ref.read(catalogProvider.notifier).refresh,
        child: ListView(
          padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            if (!ready)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Card(
                  child: ListTile(
                    leading: Icon(Icons.keyboard_rounded, color: theme.colorScheme.primary),
                    title: Text(l10n.homeKeyboardBanner),
                    trailing: TextButton(
                      onPressed: () => context.go(Routes.keyboard),
                      child: Text(l10n.homeKeyboardAction),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SearchBar(
                hintText: l10n.searchHint,
                leading: const Icon(Icons.search_rounded),
                elevation: const WidgetStatePropertyAll(0),
                textInputAction: TextInputAction.search,
                onSubmitted: (text) => explore(context, ref, ThemeQuery(text: text.trim())),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                children: [
                  for (final (icon, title, _, route) in contentLinks(l10n))
                    Expanded(
                      child: Card(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => context.push(route),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Column(
                              children: [
                                Icon(icon, color: theme.colorScheme.primary),
                                const SizedBox(height: 4),
                                Text(
                                  title,
                                  style: theme.textTheme.labelMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ...switch (catalog) {
              AsyncData(value: final state) => _catalog(context, ref, state),
              AsyncError() => const [SizedBox(height: 360, child: CatalogError())],
              _ => const [
                Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            },
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: _StudioCard(onTap: () => context.go(Routes.create)),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _catalog(BuildContext context, WidgetRef ref, CatalogState state) {
    final l10n = AppLocalizations.of(context);
    final catalog = state.catalog;
    final language = Localizations.localeOf(context).languageCode;
    List<CatalogTheme> find(ThemeQuery query) => catalog.find(query, language);
    const trending = ThemeQuery(sort: ThemeSort.trending);
    const newest = ThemeQuery(sort: ThemeSort.newest);
    const free = ThemeQuery(access: AccessFilter.free);
    const premium = ThemeQuery(access: AccessFilter.premium);
    return [
      if (state.offline) OfflineBanner(catalog.fetchedAt),
      if (catalog.collections.isNotEmpty)
        SizedBox(
          height: 156,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            itemCount: catalog.collections.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final collection = catalog.collections[index];
              return _CollectionBanner(
                collection: collection,
                cover: catalog.themesOf(collection.themeIds).firstOrNull,
              );
            },
          ),
        ),
      if (catalog.popularCategories.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Semantics(
            header: true,
            child: Text(l10n.popularCategories, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: catalog.popularCategories.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = catalog.popularCategories[index];
              return ActionChip(
                avatar: Icon(categoryIcon(category.icon), size: 18),
                label: Text(category.name.of(language)),
                onPressed: () => explore(context, ref, ThemeQuery(category: category.slug)),
              );
            },
          ),
        ),
      ],
      ThemeCarousel(
        title: l10n.sortTrending,
        themes: find(trending),
        onSeeAll: () => explore(context, ref, trending),
      ),
      ThemeCarousel(
        title: l10n.sortNewest,
        themes: find(newest),
        onSeeAll: () => explore(context, ref, newest),
      ),
      ThemeCarousel(
        title: l10n.freeThemes,
        themes: find(free),
        onSeeAll: () => explore(context, ref, free),
      ),
      ThemeCarousel(
        title: l10n.premiumThemes,
        themes: find(premium),
        onSeeAll: () => explore(context, ref, premium),
      ),
    ];
  }
}

/// A collection of the moment (featured, seasonal, editorial), over the preview of its first theme.
class _CollectionBanner extends StatelessWidget {
  const _CollectionBanner({required this.collection, required this.cover});

  final CatalogCollection collection;
  final CatalogTheme? cover;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: 280,
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: () => context.push(Routes.collectionOf(collection.slug)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CatalogImage(cover?.preview),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xCC000000)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      collection.name.of(language),
                      style: text.titleMedium?.copyWith(color: Colors.white),
                    ),
                    if (collection.description.of(language) case final description
                        when description.isNotEmpty)
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: Colors.white70),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudioCard extends StatelessWidget {
  const _StudioCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Ink(
          decoration: BoxDecoration(
            gradient: KzColors.brandGradient,
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Icon(Icons.brush_rounded, color: Colors.white, size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.studioTitle, style: text.titleMedium?.copyWith(color: Colors.white)),
                    Text(l10n.studioText, style: text.bodyMedium?.copyWith(color: Colors.white)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
