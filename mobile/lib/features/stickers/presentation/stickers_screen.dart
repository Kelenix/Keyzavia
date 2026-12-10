import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../ads/presentation/ad_widgets.dart';
import '../../billing/application/billing_providers.dart';
import '../../billing/presentation/unlock_options.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/presentation/catalog_widgets.dart';
import '../../content/application/content_providers.dart';
import '../../content/domain/downloaded_content.dart';
import '../../content/presentation/content_widgets.dart';
import '../../keyboard/application/keyboard_providers.dart';

final _downloadedPacks = downloadsProvider(ContentKind.stickerPack);

/// Sticker packs (INTAKE §10, §11): downloaded here, then sent from the keyboard; a premium pack
/// once bought (§12.2). The gallery shows one native ad among its packs (§13).
class StickersScreen extends ConsumerWidget {
  const StickersScreen({super.key});

  /// After a few packs, so that the first ones are seen before any ad.
  static const _adPosition = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final downloaded = ref.watch(_downloadedPacks).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.stickersTitle)),
      body: switch (ref.watch(catalogProvider)) {
        AsyncData(value: final state) => ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (state.offline) OfflineBanner(state.catalog.fetchedAt),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(l10n.stickersHint, style: Theme.of(context).textTheme.bodySmall),
            ),
            if (state.catalog.stickerPacks.isEmpty && downloaded.isEmpty)
              EmptyState(icon: Icons.sticky_note_2_outlined, title: l10n.stickersEmpty),
            for (final (index, pack) in state.catalog.stickerPacks.indexed) ...[
              if (index == _adPosition) const NativeAdCard(),
              _PackTile(
                slug: pack.slug,
                name: pack.name,
                pack: pack,
                downloaded: downloaded.any((copy) => copy.slug == pack.slug),
              ),
            ],
            if (state.catalog.stickerPacks.length <= _adPosition) const NativeAdCard(),
            // Withdrawn from the catalog, still on the phone and in the keyboard.
            for (final copy in downloaded)
              if (state.catalog.stickerPacks.every((pack) => pack.slug != copy.slug))
                _PackTile(slug: copy.slug, name: copy.name, downloaded: true),
          ],
        ),
        AsyncError() => const CatalogError(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _PackTile extends ConsumerWidget {
  const _PackTile({required this.slug, required this.name, required this.downloaded, this.pack});

  final String slug;
  final LocalizedText name;
  final bool downloaded;
  final CatalogStickerPack? pack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pack = this.pack;
    final progress = pack == null ? null : watchProgress(ref, pack);
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.smallRadius),
        child: SizedBox.square(dimension: 56, child: CatalogImage(pack?.thumbnail)),
      ),
      title: Text(name.of(Localizations.localeOf(context).languageCode)),
      subtitle: pack == null
          ? null
          : Text('${l10n.stickerCount(pack.count)} · ${formatSize(l10n, pack.sizeBytes)}'),
      trailing: switch ((pack, progress)) {
        (_, final progress?) => SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(value: progress),
        ),
        _ when downloaded => Icon(Icons.check_circle_rounded, color: context.brand.accent),
        (final pack?, _) when !ref.watch(rightsProvider).allowsItem(pack, DateTime.now()) =>
          const PremiumBadge(),
        (final pack?, _) => IconButton(
          tooltip: l10n.download,
          icon: const Icon(Icons.download_rounded),
          onPressed: () => _download(context, ref, pack),
        ),
        _ => null,
      },
      onTap: () => context.push(Routes.stickerPackOf(slug)),
    );
  }
}

Future<void> _download(BuildContext context, WidgetRef ref, CatalogStickerPack pack) =>
    runContentAction(
      context,
      () => ref.read(_downloadedPacks.notifier).download(pack),
      done: AppLocalizations.of(context).stickerPackDownloaded,
    );

/// A pack's page: its stickers once downloaded, each one can join the keyboard's favorites.
class StickerPackScreen extends ConsumerWidget {
  const StickerPackScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final catalog = ref.watch(catalogProvider);
    final copies = ref.watch(_downloadedPacks);
    final pack = catalog.value?.catalog.stickerPacks.where((pack) => pack.slug == slug).firstOrNull;
    final copy = copies.value?.where((copy) => copy.slug == slug).firstOrNull;
    final name = (pack?.name ?? copy?.name)?.of(language);
    if (name == null) {
      return Scaffold(
        appBar: AppBar(),
        body: catalog.isLoading || copies.isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off_rounded, title: l10n.contentUnavailable),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: [
          if (copy != null)
            IconButton(
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _delete(context, ref, copy, name),
            ),
        ],
      ),
      body: copy != null ? _Stickers(copy) : _NotDownloaded(pack!),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    DownloadedContent copy,
    String name,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (!await confirmDelete(context, l10n.deletePackConfirm(name)) || !context.mounted) return;
    await runContentAction(
      context,
      () => ref.read(_downloadedPacks.notifier).delete(copy),
      done: l10n.packDeleted,
    );
  }
}

class _NotDownloaded extends ConsumerWidget {
  const _NotDownloaded(this.pack);

  final CatalogStickerPack pack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final description = pack.description.of(Localizations.localeOf(context).languageCode);
    final progress = watchProgress(ref, pack);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.smallRadius),
            child: SizedBox.square(dimension: 160, child: CatalogImage(pack.thumbnail)),
          ),
        ),
        if (description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(description, style: Theme.of(context).textTheme.bodyLarge),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('${l10n.stickerCount(pack.count)} · ${formatSize(l10n, pack.sizeBytes)}'),
        ),
        Text(l10n.stickerPackDownloadHint, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        if (!ref.watch(rightsProvider).allowsItem(pack, DateTime.now()))
          UnlockOptions(pack)
        else if (progress != null)
          LinearProgressIndicator(value: progress)
        else
          FilledButton.icon(
            onPressed: () => _download(context, ref, pack),
            icon: const Icon(Icons.download_rounded),
            label: Text(l10n.download),
          ),
      ],
    );
  }
}

class _Stickers extends ConsumerWidget {
  const _Stickers(this.copy);

  final DownloadedContent copy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(keyboardFavoritesProvider).value?.stickers ?? const [];
    final stickers = [...copy.files.where((file) => file.endsWith('.png'))];
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Text(l10n.stickerPackHint, style: Theme.of(context).textTheme.bodySmall),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 112,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: stickers.length,
            itemBuilder: (context, index) {
              final file = stickers[index];
              final sticker = file.substring(0, file.length - '.png'.length);
              final id = '${copy.slug}/$sticker';
              final favorite = favorites.contains(id);
              return Semantics(
                label: sticker.replaceAll('-', ' '),
                selected: favorite,
                button: true,
                onTapHint: favorite ? l10n.removeFavorite : l10n.addFavorite,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                  onTap: () => ref
                      .read(keyboardFavoritesProvider.notifier)
                      .change((favorites) => favorites.toggleSticker(id)),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Image.file(
                            File('${copy.directory.path}/$file'),
                            errorBuilder: (context, error, stack) =>
                                const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                      if (favorite)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Icon(Icons.star_rounded, size: 20, color: context.brand.accent),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
