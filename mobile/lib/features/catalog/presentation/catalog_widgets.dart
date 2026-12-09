import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../themes/application/theme_providers.dart';
import '../../themes/presentation/theme_tile.dart';
import '../application/catalog_providers.dart';
import '../domain/catalog.dart';

/// A catalog picture, saved on the phone the first time it is shown.
class CatalogImage extends ConsumerWidget {
  const CatalogImage(this.path, {super.key});

  final String? path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    final placeholder = ColoredBox(color: color, child: const SizedBox.expand());
    final path = this.path;
    if (path == null) return placeholder;
    return ref
        .watch(catalogImageProvider(path))
        .when(
          data: (file) => Image.file(file, fit: BoxFit.cover, gaplessPlayback: true),
          loading: () => placeholder,
          error: (error, stack) => ColoredBox(
            color: color,
            child: const Center(child: Icon(Icons.image_not_supported_outlined)),
          ),
        );
  }
}

class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return DecoratedBox(
      decoration: BoxDecoration(color: brand.premium, borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.workspace_premium_rounded, size: 14, color: brand.onPremium),
            const SizedBox(width: 4),
            Text(
              AppLocalizations.of(context).premium,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: brand.onPremium, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// A catalog theme; opens its page.
class CatalogThemeTile extends ConsumerWidget {
  const CatalogThemeTile(this.theme, {super.key});

  final CatalogTheme theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return ThemeTile(
      label: theme.name.of(language),
      hint: theme.isFree ? l10n.free : l10n.premium,
      preview: CatalogImage(theme.thumbnail),
      selected: ref.watch(appliedThemeProvider) == theme.slug,
      badge: theme.isFree ? null : const PremiumBadge(),
      onTap: () => context.push(Routes.themeOf(theme.slug)),
    );
  }
}

/// Catalog themes in a grid built as it scrolls (a sliver), two columns or more.
class CatalogThemeGrid extends StatelessWidget {
  const CatalogThemeGrid(this.themes, {super.key});

  final List<CatalogTheme> themes;

  static const _spacing = 12.0;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final columns = max(2, (width / 220).floor());
        final tile = (width - _spacing * (columns - 1)) / columns;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: _spacing,
            mainAxisSpacing: 16,
            mainAxisExtent: ThemeTile.heightFor(tile),
          ),
          itemCount: themes.length,
          itemBuilder: (context, index) => CatalogThemeTile(themes[index]),
        );
      },
    ),
  );
}

/// A titled row of themes that scrolls sideways (Home sections).
class ThemeCarousel extends StatelessWidget {
  const ThemeCarousel({super.key, required this.title, required this.themes, this.onSeeAll});

  final String title;
  final List<CatalogTheme> themes;
  final VoidCallback? onSeeAll;

  static const _width = 168.0;
  static const _count = 10;

  @override
  Widget build(BuildContext context) {
    if (themes.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
              ),
              if (onSeeAll != null)
                TextButton(onPressed: onSeeAll, child: Text(AppLocalizations.of(context).seeAll)),
            ],
          ),
        ),
        SizedBox(
          height: ThemeTile.heightFor(_width),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: min(themes.length, _count),
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) =>
                SizedBox(width: _width, child: CatalogThemeTile(themes[index])),
          ),
        ),
      ],
    );
  }
}

/// The catalog could not be loaded and none is saved on the phone yet.
class CatalogError extends ConsumerWidget {
  const CatalogError({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.cloud_off_rounded,
      title: l10n.catalogUnavailable,
      message: l10n.catalogUnavailableHint,
      action: FilledButton(
        onPressed: ref.read(catalogProvider.notifier).refresh,
        child: Text(l10n.retry),
      ),
    );
  }
}

/// Shown above the saved catalog while the server cannot be reached.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner(this.fetchedAt, {super.key});

  final DateTime fetchedAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = DateFormat.yMMMd(l10n.localeName).add_Hm().format(fetchedAt.toLocal());
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 18, color: context.brand.subtleText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.catalogOffline(date),
              style: theme.textTheme.bodySmall?.copyWith(color: context.brand.subtleText),
            ),
          ),
        ],
      ),
    );
  }
}

/// Icon names a category can be given in the back-office.
IconData categoryIcon(String? name) => switch (name) {
  'public' => Icons.public_rounded,
  'favorite' => Icons.favorite_rounded,
  'sports_esports' => Icons.sports_esports_rounded,
  'cruelty_free' => Icons.cruelty_free_rounded,
  'auto_awesome' => Icons.auto_awesome_rounded,
  'sports_soccer' => Icons.sports_soccer_rounded,
  'park' => Icons.park_rounded,
  'crop_square' => Icons.crop_square_rounded,
  'diamond' => Icons.diamond_rounded,
  'bolt' => Icons.bolt_rounded,
  'pets' => Icons.pets_rounded,
  'celebration' => Icons.celebration_rounded,
  'category' => Icons.category_rounded,
  'photo_camera' => Icons.photo_camera_rounded,
  _ => Icons.palette_rounded,
};

/// "1,2 Mo", "350 KB"…
String formatSize(AppLocalizations l10n, int bytes) {
  final format = NumberFormat.decimalPatternDigits(locale: l10n.localeName, decimalDigits: 1);
  return bytes < 1024 * 1024
      ? l10n.sizeKb(format.format(bytes / 1024))
      : l10n.sizeMb(format.format(bytes / (1024 * 1024)));
}
