import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/platform/keyboard_bridge.dart';
import '../../../core/storage/preferences.dart';
import '../data/catalog_repository.dart';
import '../domain/catalog.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(
    backend: ref.watch(backendProvider),
    cacheFile: File('${ref.watch(platformInfoProvider).filesDirectory}/catalog/catalog.json'),
  ),
);

final catalogImagesProvider = Provider<CatalogImages>(
  (ref) => CatalogImages(
    backend: ref.watch(backendProvider),
    directory: Directory('${ref.watch(platformInfoProvider).cacheDirectory}/catalog'),
  ),
);

/// A catalog picture saved on the phone (downloaded the first time it is shown).
final catalogImageProvider = FutureProvider.autoDispose.family<File, String>(
  (ref, path) => ref.watch(catalogImagesProvider).file(path),
);

/// The catalog, and whether it is the saved copy because the server could not be reached.
class CatalogState {
  const CatalogState(this.catalog, {this.offline = false});

  final Catalog catalog;
  final bool offline;
}

/// Shows the saved catalog at once, then asks the server for the current one. Asks again when the
/// app comes back to the foreground after a while (INTAKE §18: synchronisation when back online).
class CatalogNotifier extends AsyncNotifier<CatalogState> {
  static const _maxAge = Duration(minutes: 30);
  Future<void>? _refreshing;

  @override
  Future<CatalogState> build() async {
    final listener = AppLifecycleListener(
      onResume: () {
        final fetchedAt = state.value?.catalog.fetchedAt;
        if (fetchedAt == null || DateTime.now().difference(fetchedAt) > _maxAge) refresh();
      },
    );
    ref.onDispose(listener.dispose);
    final repository = ref.watch(catalogRepositoryProvider);
    final saved = await repository.cached();
    if (saved == null) return CatalogState(await repository.fetch());
    unawaited(Future.microtask(refresh));
    return CatalogState(saved);
  }

  Future<void> refresh() => _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    final current = state.value;
    if (current == null) state = const AsyncLoading();
    try {
      final catalog = await ref.read(catalogRepositoryProvider).fetch();
      if (ref.mounted) state = AsyncData(CatalogState(catalog));
    } catch (error, stack) {
      // Offline or server down: keep browsing the saved copy.
      if (!ref.mounted) return;
      state = current == null
          ? AsyncError(error, stack)
          : AsyncData(CatalogState(current.catalog, offline: true));
    }
  }
}

final catalogProvider = AsyncNotifierProvider<CatalogNotifier, CatalogState>(
  CatalogNotifier.new,
);

/// Explorer's search, category, free or premium filter, and order.
class ThemeQueryNotifier extends Notifier<ThemeQuery> {
  @override
  ThemeQuery build() => const ThemeQuery();

  void set(ThemeQuery query) => state = query;
}

final themeQueryProvider = NotifierProvider<ThemeQueryNotifier, ThemeQuery>(
  ThemeQueryNotifier.new,
);

/// Favorite themes (catalog ids), kept on the phone, most recent last. They follow the account
/// once it exists (Inc-11, H11).
class FavoritesNotifier extends Notifier<Set<String>> {
  static const key = 'favorites.themes';

  @override
  Set<String> build() => {...?ref.watch(preferencesProvider).getStringList(key)};

  Future<void> toggle(String themeId) {
    state = state.contains(themeId) ? ({...state}..remove(themeId)) : {...state, themeId};
    return ref.read(preferencesProvider).setStringList(key, state.toList());
  }

  /// The account's favorites at sign-in, none at sign-out (ADR-055).
  Future<void> replaceAll(Set<String> themeIds) {
    state = {...themeIds};
    return ref.read(preferencesProvider).setStringList(key, state.toList());
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(
  FavoritesNotifier.new,
);
