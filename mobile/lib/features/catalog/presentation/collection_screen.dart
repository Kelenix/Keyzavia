import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../application/catalog_providers.dart';
import 'catalog_widgets.dart';

/// The themes of a collection (featured, seasonal or editorial), in the back-office's order.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final catalog = ref.watch(catalogProvider).value?.catalog;
    final collection = catalog?.collections.where((c) => c.slug == slug).firstOrNull;
    if (catalog == null || collection == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(icon: Icons.search_off_rounded, title: l10n.collectionUnavailable),
      );
    }
    final description = collection.description.of(language);
    return Scaffold(
      appBar: AppBar(title: Text(collection.name.of(language))),
      body: CustomScrollView(
        slivers: [
          if (description.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              sliver: SliverToBoxAdapter(child: Text(description)),
            ),
          CatalogThemeGrid(catalog.themesOf(collection.themeIds)),
          const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
        ],
      ),
    );
  }
}
