import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../application/emoji_providers.dart';
import '../domain/emoji_catalog.dart';

/// Emojis (INTAKE §10, §11): every category, a search, skin tones, and the favorites the keyboard
/// shows in its own tab.
class EmojiScreen extends ConsumerStatefulWidget {
  const EmojiScreen({super.key});

  @override
  ConsumerState<EmojiScreen> createState() => _EmojiScreenState();
}

class _EmojiScreenState extends ConsumerState<EmojiScreen> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(keyboardFavoritesProvider).value?.emojis ?? const [];
    return DefaultTabController(
      length: EmojiGroup.values.length + 1,
      initialIndex: 1, // Smileys; the favorites are just before.
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.emojisTitle)),
        body: ref
            .watch(emojiCatalogProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) =>
                  EmptyState(icon: Icons.error_outline_rounded, title: l10n.errorGeneric),
              data: (catalog) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Text(l10n.emojisHint, style: Theme.of(context).textTheme.bodySmall),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SearchBar(
                      hintText: l10n.emojiSearchHint,
                      leading: const Icon(Icons.search_rounded),
                      elevation: const WidgetStatePropertyAll(0),
                      onChanged: (text) => setState(() => _query = text),
                    ),
                  ),
                  if (_query.trim().isNotEmpty)
                    Expanded(
                      child: _EmojiGrid(
                        catalog,
                        [for (final emoji in catalog.search(_query)) emoji.value],
                        favorites,
                        empty: l10n.emojiNoResults,
                      ),
                    )
                  else ...[
                    TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: [
                        Tab(icon: Icon(Icons.star_rounded, semanticLabel: l10n.favorites)),
                        for (final group in EmojiGroup.values)
                          Tab(icon: Icon(_icons[group], semanticLabel: _groupName(l10n, group))),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _EmojiGrid(
                            catalog,
                            favorites,
                            favorites,
                            empty: l10n.emojiFavoritesEmpty,
                          ),
                          for (final group in EmojiGroup.values)
                            _EmojiGrid(
                              catalog,
                              [for (final emoji in catalog.of(group)) emoji.value],
                              favorites,
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
      ),
    );
  }

  static const _icons = {
    EmojiGroup.smileys: Icons.emoji_emotions_outlined,
    EmojiGroup.people: Icons.emoji_people_rounded,
    EmojiGroup.animals: Icons.emoji_nature_outlined,
    EmojiGroup.food: Icons.emoji_food_beverage_outlined,
    EmojiGroup.travel: Icons.emoji_transportation_rounded,
    EmojiGroup.activities: Icons.emoji_events_outlined,
    EmojiGroup.objects: Icons.emoji_objects_outlined,
    EmojiGroup.symbols: Icons.emoji_symbols_rounded,
    EmojiGroup.flags: Icons.emoji_flags_outlined,
  };

  static String _groupName(AppLocalizations l10n, EmojiGroup group) => switch (group) {
    EmojiGroup.smileys => l10n.emojiGroupSmileys,
    EmojiGroup.people => l10n.emojiGroupPeople,
    EmojiGroup.animals => l10n.emojiGroupAnimals,
    EmojiGroup.food => l10n.emojiGroupFood,
    EmojiGroup.travel => l10n.emojiGroupTravel,
    EmojiGroup.activities => l10n.emojiGroupActivities,
    EmojiGroup.objects => l10n.emojiGroupObjects,
    EmojiGroup.symbols => l10n.emojiGroupSymbols,
    EmojiGroup.flags => l10n.emojiGroupFlags,
  };
}

class _EmojiGrid extends StatelessWidget {
  const _EmojiGrid(this.catalog, this.values, this.favorites, {this.empty});

  final EmojiCatalog catalog;
  final List<String> values;
  final List<String> favorites;

  /// Shown when there is nothing to show.
  final String? empty;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty && empty != null) {
      return EmptyState(icon: Icons.emoji_emotions_outlined, title: empty!);
    }
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 52),
      itemCount: values.length,
      itemBuilder: (context, index) {
        final value = values[index];
        return _EmojiCell(
          value: value,
          name: catalog.nameOf(value),
          favorite: favorites.contains(value),
          variants: [
            if (catalog.find(value) case final emoji? when emoji.variants.isNotEmpty) ...[
              emoji.value,
              ...emoji.variants,
            ],
          ],
        );
      },
    );
  }
}

/// A tap adds to or removes from the favorites; a long press shows the skin tones.
class _EmojiCell extends ConsumerWidget {
  const _EmojiCell({
    required this.value,
    required this.name,
    required this.favorite,
    this.variants = const [],
  });

  final String value;
  final String name;
  final bool favorite;

  /// The emoji and its skin tones, empty if it has none.
  final List<String> variants;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: name,
      selected: favorite,
      button: true,
      onTapHint: favorite ? l10n.removeFavorite : l10n.addFavorite,
      onLongPressHint: variants.isEmpty ? null : l10n.emojiSkinTones,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => ref
            .read(keyboardFavoritesProvider.notifier)
            .change((favorites) => favorites.toggleEmoji(value)),
        onLongPress: variants.isEmpty
            ? null
            : () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                builder: (context) => _SkinTones(name, variants),
              ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(value, style: const TextStyle(fontSize: 30)),
            if (favorite)
              Positioned(
                top: 2,
                right: 2,
                child: Icon(Icons.star_rounded, size: 14, color: context.brand.accent),
              ),
            if (variants.isNotEmpty)
              Positioned(
                bottom: 4,
                right: 4,
                child: Icon(
                  Icons.circle,
                  size: 5,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SkinTones extends ConsumerWidget {
  const _SkinTones(this.name, this.values);

  final String name;
  final List<String> values;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(keyboardFavoritesProvider).value?.emojis ?? const [];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleMedium),
            Text(l10n.emojiSkinTones, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              children: [
                for (final value in values)
                  SizedBox.square(
                    dimension: 52,
                    child: _EmojiCell(
                      value: value,
                      name: name,
                      favorite: favorites.contains(value),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
