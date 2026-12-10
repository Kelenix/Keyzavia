import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../ads/application/ads_providers.dart';
import '../../billing/application/billing_providers.dart';
import '../../billing/presentation/unlock_options.dart';
import '../../content/presentation/content_widgets.dart';
import '../../statistics/application/statistics.dart';
import '../../themes/application/theme_providers.dart';
import '../../themes/presentation/theme_tile.dart';
import '../application/catalog_providers.dart';
import '../domain/catalog.dart';
import 'catalog_widgets.dart';

/// A theme's page (INTAKE §8.2, §11): preview, description, keywords, details, favorite, and
/// the button that downloads and applies it at once.
class ThemeDetailsScreen extends ConsumerStatefulWidget {
  const ThemeDetailsScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<ThemeDetailsScreen> createState() => _ThemeDetailsScreenState();
}

class _ThemeDetailsScreenState extends ConsumerState<ThemeDetailsScreen> {
  @override
  void initState() {
    super.initState();
    final theme = ref.read(catalogProvider).value?.catalog.theme(widget.slug);
    if (theme != null) ref.read(statisticsProvider).record('theme_viewed', {'theme_id': theme.id});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(catalogProvider);
    final theme = catalog.value?.catalog.theme(widget.slug);
    if (theme == null) {
      return Scaffold(
        appBar: AppBar(),
        body: catalog.isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off_rounded, title: l10n.themeUnavailable),
      );
    }
    final language = Localizations.localeOf(context).languageCode;
    final text = Theme.of(context).textTheme;
    final favorite = ref.watch(favoritesProvider).contains(theme.id);
    final category = catalog.value!.catalog.category(theme.category);
    final (action, _) = ref.watch(themeActionProvider(theme));
    final until = ref.watch(rightsProvider).rightTo(theme.kind, theme.slug, DateTime.now())?.until;
    // Leaving a theme's page is a natural pause for an interstitial (§13), rare as it is.
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) ref.read(interstitialProvider.notifier).maybeShow();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(theme.name.of(language)),
          actions: [
            IconButton(
              tooltip: favorite ? l10n.removeFavorite : l10n.addFavorite,
              isSelected: favorite,
              onPressed: () => ref.read(favoritesProvider.notifier).toggle(theme.id),
              icon: const Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(Icons.favorite_rounded, color: context.brand.accent),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.smallRadius),
              child: AspectRatio(
                aspectRatio: ThemeTile.aspectRatio,
                child: Semantics(
                  image: true,
                  label: l10n.themePreview(theme.name.of(language)),
                  child: CatalogImage(theme.preview ?? theme.thumbnail),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (category != null)
                  Chip(
                    avatar: Icon(categoryIcon(category.icon), size: 18),
                    label: Text(category.name.of(language)),
                  ),
                if (theme.isFree) Chip(label: Text(l10n.free)) else const PremiumBadge(),
              ],
            ),
            if (theme.description.of(language) case final description when description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(description, style: text.bodyLarge),
              ),
            const SizedBox(height: 20),
            _MainButton(theme),
            if (action == ThemeAction.applied)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: TextField(
                  decoration: InputDecoration(
                    labelText: l10n.tryField,
                    prefixIcon: const Icon(Icons.keyboard_rounded),
                  ),
                ),
              ),
            if (theme.tags.isNotEmpty) ...[
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [for (final tag in theme.tags) Chip(label: Text('#$tag'))],
              ),
            ],
            const SizedBox(height: 12),
            _Detail(Icons.download_rounded, l10n.downloadCount(theme.downloads)),
            if (theme.sizeBytes > 0)
              _Detail(Icons.sd_storage_outlined, formatSize(l10n, theme.sizeBytes)),
            _Detail(Icons.update_rounded, l10n.themeVersion(theme.version)),
            if (theme.publishedAt case final date?)
              _Detail(
                Icons.event_rounded,
                DateFormat.yMMMd(l10n.localeName).format(date.toLocal()),
              ),
            if (until != null)
              _Detail(
                Icons.timer_outlined,
                l10n.unlockedUntil(DateFormat.E(l10n.localeName).add_Hm().format(until.toLocal())),
              ),
            if (theme.license.isNotEmpty) _Detail(Icons.verified_outlined, theme.license),
          ],
        ),
      ),
    );
  }
}

class _MainButton extends ConsumerWidget {
  const _MainButton(this.theme);

  final CatalogTheme theme;

  Future<void> _use(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return runContentAction(
      context,
      () => ref.read(appliedThemeProvider.notifier).use(theme),
      done: l10n.themeApplied,
      unavailable: l10n.themeUnavailable,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (action, progress) = ref.watch(themeActionProvider(theme));
    void use() => _use(context, ref);
    return switch (action) {
      ThemeAction.downloading => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 8),
          Text(l10n.downloading(((progress ?? 0) * 100).round()), textAlign: TextAlign.center),
        ],
      ),
      ThemeAction.download => FilledButton.icon(
        onPressed: use,
        icon: const Icon(Icons.download_rounded),
        label: Text(l10n.downloadAndApply),
      ),
      ThemeAction.update => FilledButton.icon(
        onPressed: use,
        icon: const Icon(Icons.system_update_alt_rounded),
        label: Text(l10n.updateTheme),
      ),
      ThemeAction.apply => FilledButton.icon(
        onPressed: use,
        icon: const Icon(Icons.check_rounded),
        label: Text(l10n.themeApply),
      ),
      ThemeAction.applied => FilledButton.tonalIcon(
        onPressed: null,
        icon: const Icon(Icons.check_circle_rounded),
        label: Text(l10n.themeInUse),
      ),
      ThemeAction.locked => UnlockOptions(theme),
    };
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, size: 20, color: context.brand.subtleText),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
