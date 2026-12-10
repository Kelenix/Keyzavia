import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../ads/presentation/ad_widgets.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/presentation/catalog_widgets.dart';

/// Explorer and search (INTAKE §8.2, §11): name or keyword, category, free or premium, and the
/// most popular, newest or trending first. Works on the saved catalog, so also offline.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late final _search = TextEditingController(text: ref.read(themeQueryProvider).text);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _set(ThemeQuery query) => ref.read(themeQueryProvider.notifier).set(query);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(themeQueryProvider);
    // A search started from Home.
    ref.listen(themeQueryProvider, (previous, next) {
      if (next.text != _search.text) _search.text = next.text;
    });
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navExplore)),
      bottomNavigationBar: const AdBanner(),
      body: switch (ref.watch(catalogProvider)) {
        AsyncData(value: final state) => RefreshIndicator(
          onRefresh: ref.read(catalogProvider.notifier).refresh,
          child: CustomScrollView(
            slivers: [
              if (state.offline) SliverToBoxAdapter(child: OfflineBanner(state.catalog.fetchedAt)),
              SliverToBoxAdapter(child: _filters(context, state.catalog, query)),
              ..._results(context, state.catalog, query),
              const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
            ],
          ),
        ),
        AsyncError() => const CatalogError(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _filters(BuildContext context, Catalog catalog, ThemeQuery query) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SearchBar(
            controller: _search,
            hintText: l10n.searchHint,
            leading: const Icon(Icons.search_rounded),
            elevation: const WidgetStatePropertyAll(0),
            textInputAction: TextInputAction.search,
            onChanged: (text) => _set(query.copyWith(text: text)),
            trailing: [
              if (query.text.isNotEmpty)
                IconButton(
                  tooltip: l10n.clearSearch,
                  onPressed: () => _set(query.copyWith(text: '')),
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final category in [null, ...catalog.categories])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: category == null ? null : Icon(categoryIcon(category.icon), size: 18),
                    label: Text(category?.name.of(language) ?? l10n.allCategories),
                    selected: query.category == category?.slug,
                    onSelected: (_) => _set(query.copyWith(category: () => category?.slug)),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<AccessFilter>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: AccessFilter.all, label: Text(l10n.filterAll)),
                    ButtonSegment(value: AccessFilter.free, label: Text(l10n.free)),
                    ButtonSegment(value: AccessFilter.premium, label: Text(l10n.premium)),
                  ],
                  selected: {query.access},
                  onSelectionChanged: (access) => _set(query.copyWith(access: access.single)),
                ),
              ),
              PopupMenuButton<ThemeSort>(
                tooltip: l10n.sortBy,
                initialValue: query.sort,
                onSelected: (sort) => _set(query.copyWith(sort: sort)),
                icon: const Icon(Icons.sort_rounded),
                itemBuilder: (context) => [
                  for (final sort in ThemeSort.values)
                    PopupMenuItem(value: sort, child: Text(_sortLabel(l10n, sort))),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _results(BuildContext context, Catalog catalog, ThemeQuery query) {
    final l10n = AppLocalizations.of(context);
    final themes = catalog.find(query, Localizations.localeOf(context).languageCode);
    if (themes.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: l10n.noResults,
            message: l10n.noResultsHint,
            action: OutlinedButton(
              onPressed: () => _set(const ThemeQuery()),
              child: Text(l10n.resetFilters),
            ),
          ),
        ),
      ];
    }
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            '${l10n.themeCount(themes.length)} · ${_sortLabel(l10n, query.sort)}',
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
      ),
      CatalogThemeGrid(themes),
    ];
  }

  static String _sortLabel(AppLocalizations l10n, ThemeSort sort) => switch (sort) {
    ThemeSort.popular => l10n.sortPopular,
    ThemeSort.newest => l10n.sortNewest,
    ThemeSort.trending => l10n.sortTrending,
  };
}
