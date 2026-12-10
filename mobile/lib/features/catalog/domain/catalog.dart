import '../../../core/text/fold.dart';

/// A text in the catalog's languages; English is always there and serves as the fallback.
extension type const LocalizedText(Map<String, String> values) {
  factory LocalizedText.fromJson(Object? json) =>
      LocalizedText({...?(json as Map<String, Object?>?)?.cast<String, String>()});

  String of(String language) => values[language] ?? values['en'] ?? '';
}

/// What the server function `content-download` serves (ADR-032).
enum ContentKind {
  theme('theme'),
  stickerPack('sticker_pack'),
  font('font'),
  sound('sound')
  ;

  const ContentKind(this.wire);

  /// The name the server uses.
  final String wire;
}

/// A catalog item the phone can download and keep for offline use.
abstract interface class Downloadable {
  ContentKind get kind;
  String get id;
  String get slug;
  LocalizedText get name;
  ContentAccess get access;
  int get sizeBytes;

  /// Picture kept with the download (thumbnail, cover), in the public bucket.
  String? get thumbnail;
}

/// Access types of H4: `premium` is included in Keyzavia Plus, `purchase` is sold on its own.
enum ContentAccess {
  free,
  premium,
  purchase
  ;

  /// A type added by a newer server is never taken for free.
  static ContentAccess parse(Object? value) =>
      values.firstWhere((access) => access.name == value, orElse: () => premium);
}

class CatalogCategory {
  const CatalogCategory({required this.slug, required this.name, this.icon});

  factory CatalogCategory.fromJson(Map<String, Object?> json) => CatalogCategory(
    slug: json['slug']! as String,
    name: LocalizedText.fromJson(json['name']),
    icon: json['icon'] as String?,
  );

  final String slug;
  final LocalizedText name;

  /// Material icon name chosen in the back-office.
  final String? icon;
}

class CatalogTheme implements Downloadable {
  const CatalogTheme({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    required this.category,
    required this.tags,
    required this.access,
    required this.version,
    required this.sizeBytes,
    required this.license,
    required this.downloads,
    this.rewardEligible = false,
    this.publishedAt,
    this.thumbnail,
    this.preview,
  });

  factory CatalogTheme.fromJson(Map<String, Object?> json) {
    final version = json['version']! as int;
    // Pictures of the current version only (paths in the public bucket).
    String? asset(String kind) => [
      for (final asset in (json['assets'] as List? ?? const []).cast<Map<String, Object?>>())
        if (asset['kind'] == kind && asset['version'] == version) asset['path']! as String,
    ].firstOrNull;
    return CatalogTheme(
      id: json['id']! as String,
      slug: json['slug']! as String,
      name: LocalizedText.fromJson(json['name']),
      description: LocalizedText.fromJson(json['description']),
      category: (json['category'] as Map<String, Object?>?)?['slug'] as String? ?? '',
      tags: (json['tags'] as List? ?? const []).cast<String>(),
      access: ContentAccess.parse(json['access_type']),
      version: version,
      sizeBytes: json['size_bytes'] as int? ?? 0,
      license: json['license'] as String? ?? '',
      downloads: json['download_count'] as int? ?? 0,
      rewardEligible: json['reward_eligible'] as bool? ?? false,
      publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
      thumbnail: asset('thumbnail'),
      preview: asset('preview'),
    );
  }

  @override
  ContentKind get kind => ContentKind.theme;
  @override
  final String id;
  @override
  final String slug;
  @override
  final LocalizedText name;
  final LocalizedText description;

  /// Slug of the category.
  final String category;
  final List<String> tags;
  @override
  final ContentAccess access;
  final int version;
  @override
  final int sizeBytes;
  final String license;
  final int downloads;

  /// Premium theme a rewarded video unlocks for a day (H7).
  final bool rewardEligible;
  final DateTime? publishedAt;
  @override
  final String? thumbnail;
  final String? preview;

  bool get isFree => access == ContentAccess.free;
}

/// Stickers come by pack; the pictures are downloaded with the pack (cover: public).
class CatalogStickerPack implements Downloadable {
  const CatalogStickerPack({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    required this.access,
    required this.count,
    required this.sizeBytes,
    this.thumbnail,
  });

  factory CatalogStickerPack.fromJson(Map<String, Object?> json) {
    final stickers = (json['stickers'] as List? ?? const []).cast<Map<String, Object?>>();
    return CatalogStickerPack(
      id: json['id']! as String,
      slug: json['slug']! as String,
      name: LocalizedText.fromJson(json['name']),
      description: LocalizedText.fromJson(json['description']),
      access: ContentAccess.parse(json['access_type']),
      count: stickers.length,
      sizeBytes: stickers.fold(0, (sum, sticker) => sum + (sticker['size_bytes'] as int? ?? 0)),
      thumbnail: json['cover_path'] as String?,
    );
  }

  @override
  ContentKind get kind => ContentKind.stickerPack;
  @override
  final String id;
  @override
  final String slug;
  @override
  final LocalizedText name;
  final LocalizedText description;
  @override
  final ContentAccess access;
  final int count;
  @override
  final int sizeBytes;
  @override
  final String? thumbnail;
}

/// A font for the keys (INTAKE §10); [isBundled] ships with the app.
class CatalogFont implements Downloadable {
  const CatalogFont({
    required this.id,
    required this.slug,
    required this.family,
    required this.access,
    required this.isBundled,
    required this.sizeBytes,
    required this.license,
    this.preview,
  });

  factory CatalogFont.fromJson(Map<String, Object?> json) => CatalogFont(
    id: json['id']! as String,
    slug: json['slug']! as String,
    family: json['family']! as String,
    access: ContentAccess.parse(json['access_type']),
    isBundled: json['is_bundled'] as bool? ?? false,
    sizeBytes: json['size_bytes'] as int? ?? 0,
    license: json['license'] as String? ?? '',
    preview: json['preview_path'] as String?,
  );

  @override
  ContentKind get kind => ContentKind.font;
  @override
  final String id;
  @override
  final String slug;
  final String family;
  @override
  LocalizedText get name => LocalizedText({'en': family});
  @override
  final ContentAccess access;
  final bool isBundled;
  @override
  final int sizeBytes;
  final String license;

  /// Sample of the font, in the public bucket.
  final String? preview;
  @override
  String? get thumbnail => null;
}

/// A key sound (INTAKE §11, screen Sounds).
class CatalogSound implements Downloadable {
  const CatalogSound({
    required this.id,
    required this.slug,
    required this.name,
    required this.access,
    required this.sizeBytes,
    required this.duration,
  });

  factory CatalogSound.fromJson(Map<String, Object?> json) => CatalogSound(
    id: json['id']! as String,
    slug: json['slug']! as String,
    name: LocalizedText.fromJson(json['name']),
    access: ContentAccess.parse(json['access_type']),
    sizeBytes: json['size_bytes'] as int? ?? 0,
    duration: Duration(milliseconds: json['duration_ms'] as int? ?? 0),
  );

  @override
  ContentKind get kind => ContentKind.sound;
  @override
  final String id;
  @override
  final String slug;
  @override
  final LocalizedText name;
  @override
  final ContentAccess access;
  @override
  final int sizeBytes;
  final Duration duration;
  @override
  String? get thumbnail => null;
}

class CatalogCollection {
  const CatalogCollection({
    required this.slug,
    required this.kind,
    required this.name,
    required this.description,
    required this.themeIds,
  });

  factory CatalogCollection.fromJson(Map<String, Object?> json) {
    final items = (json['items'] as List? ?? const []).cast<Map<String, Object?>>().toList()
      ..sort((a, b) => (a['position'] as int? ?? 0).compareTo(b['position'] as int? ?? 0));
    return CatalogCollection(
      slug: json['slug']! as String,
      kind: json['kind']! as String,
      name: LocalizedText.fromJson(json['name']),
      description: LocalizedText.fromJson(json['description']),
      themeIds: [
        for (final item in items)
          if (item['theme_id'] case final String id) id,
      ],
    );
  }

  final String slug;

  /// `featured`, `seasonal` or `editorial`.
  final String kind;
  final LocalizedText name;
  final LocalizedText description;
  final List<String> themeIds;
}

enum ThemeSort { popular, newest, trending }

enum AccessFilter { all, free, premium }

/// What Explorer shows: a search, a category, free or premium, and an order.
class ThemeQuery {
  const ThemeQuery({
    this.text = '',
    this.category,
    this.access = AccessFilter.all,
    this.sort = ThemeSort.popular,
  });

  final String text;
  final String? category;
  final AccessFilter access;
  final ThemeSort sort;

  ThemeQuery copyWith({
    String? text,
    String? Function()? category,
    AccessFilter? access,
    ThemeSort? sort,
  }) => ThemeQuery(
    text: text ?? this.text,
    category: category == null ? this.category : category(),
    access: access ?? this.access,
    sort: sort ?? this.sort,
  );
}

/// What a product unlocks (§12.2): catalog items, the removal of ads, or Keyzavia Plus.
enum ProductKind {
  content,
  removeAds,
  plus
  ;

  static ProductKind parse(Object? value) => switch (value) {
    'remove_ads' => removeAds,
    'plus' => plus,
    _ => content,
  };
}

/// A product sold on Google Play. Its price is always the store's, in the user's currency
/// (§12.2); [referencePriceMicros] only serves the local simulation.
class CatalogProduct {
  const CatalogProduct({
    required this.storeId,
    required this.kind,
    required this.name,
    required this.itemIds,
    this.isSubscription = false,
    this.referencePriceMicros,
    this.referenceCurrency = 'USD',
  });

  factory CatalogProduct.fromJson(Map<String, Object?> json) => CatalogProduct(
    storeId: json['store_product_id']! as String,
    kind: ProductKind.parse(json['kind']),
    name: LocalizedText.fromJson(json['name']),
    isSubscription: json['type'] == 'subscription',
    referencePriceMicros: json['reference_price_micros'] as int?,
    referenceCurrency: json['reference_currency'] as String? ?? 'USD',
    itemIds: {
      for (final item in (json['items'] as List? ?? const []).cast<Map<String, Object?>>())
        ...item.values.whereType<String>(),
    },
  );

  /// Id of the product in Google Play (`kz_...`).
  final String storeId;
  final ProductKind kind;
  final LocalizedText name;
  final bool isSubscription;
  final int? referencePriceMicros;
  final String referenceCurrency;

  /// Ids of the themes, sticker packs, fonts and sounds it unlocks.
  final Set<String> itemIds;
}

/// The published catalog, as last received from the server (kept on the phone for offline use).
class Catalog {
  Catalog({
    required this.categories,
    required this.themes,
    required this.collections,
    required this.trending,
    required this.fetchedAt,
    this.stickerPacks = const [],
    this.fonts = const [],
    this.sounds = const [],
    this.products = const [],
    this.settings = const {},
  });

  /// Rows as the server returns them (catalog_repository.dart), also the format of the cache.
  factory Catalog.fromJson(Map<String, Object?> json) {
    List<Map<String, Object?>> rows(String key) =>
        (json[key] as List? ?? const []).cast<Map<String, Object?>>();
    return Catalog(
      categories: rows('categories').map(CatalogCategory.fromJson).toList(),
      themes: rows('themes').map(CatalogTheme.fromJson).toList(),
      collections: rows('collections').map(CatalogCollection.fromJson).toList(),
      trending: [for (final row in rows('trends')) row['theme_id']! as String],
      fetchedAt: DateTime.parse(json['fetchedAt']! as String),
      stickerPacks: rows('sticker_packs').map(CatalogStickerPack.fromJson).toList(),
      fonts: rows('fonts').map(CatalogFont.fromJson).toList(),
      sounds: rows('sounds').map(CatalogSound.fromJson).toList(),
      products: rows('products').map(CatalogProduct.fromJson).toList(),
      settings: {for (final row in rows('settings')) row['key']! as String: row['value']},
    );
  }

  final List<CatalogCategory> categories;

  /// In the order chosen in the back-office.
  final List<CatalogTheme> themes;
  final List<CatalogCollection> collections;

  /// Theme ids, most downloaded in the last days first.
  final List<String> trending;
  final DateTime fetchedAt;

  /// In the order chosen in the back-office, like [themes].
  final List<CatalogStickerPack> stickerPacks;
  final List<CatalogFont> fonts;
  final List<CatalogSound> sounds;

  /// What is on sale, active products only (RLS).
  final List<CatalogProduct> products;

  /// Public settings of the back-office (§15.6) by key, e.g. `free_limits`.
  final Map<String, Object?> settings;

  late final Map<String, CatalogTheme> _byId = {for (final theme in themes) theme.id: theme};
  late final Map<String, CatalogTheme> _bySlug = {for (final theme in themes) theme.slug: theme};

  CatalogTheme? theme(String slug) => _bySlug[slug];
  CatalogTheme? themeById(String id) => _byId[id];

  /// The one-time products that unlock [item]: the item alone first, then the packs holding it.
  List<CatalogProduct> productsFor(Downloadable item) => [
    ...products.where((p) => p.kind == ProductKind.content && p.itemIds.contains(item.id)),
  ]..sort((a, b) => a.itemIds.length.compareTo(b.itemIds.length));

  CatalogProduct? get removeAds =>
      products.where((product) => product.kind == ProductKind.removeAds).firstOrNull;

  /// The monthly Keyzavia Plus subscription (ADR-048).
  CatalogProduct? get plus => products
      .where((product) => product.kind == ProductKind.plus && product.isSubscription)
      .firstOrNull;

  CatalogCategory? category(String slug) => categories.where((c) => c.slug == slug).firstOrNull;

  List<CatalogTheme> themesOf(Iterable<String> ids) => [...ids.map(themeById).nonNulls];

  /// Categories by number of downloads of their themes.
  List<CatalogCategory> get popularCategories {
    final downloads = <String, int>{};
    for (final theme in themes) {
      downloads[theme.category] = (downloads[theme.category] ?? 0) + theme.downloads;
    }
    return [...categories.where((c) => downloads.containsKey(c.slug))]
      ..sort((a, b) => downloads[b.slug]!.compareTo(downloads[a.slug]!));
  }

  List<CatalogTheme> find(ThemeQuery query, String language) {
    final words = foldText(query.text).split(' ').where((word) => word.isNotEmpty).toList();
    final found = themes.where((theme) {
      if (query.category != null && theme.category != query.category) return false;
      if (query.access == AccessFilter.free && !theme.isFree) return false;
      if (query.access == AccessFilter.premium && theme.isFree) return false;
      if (words.isEmpty) return true;
      // Name in the user's language and in English, and keywords.
      final text = foldText(
        '${theme.name.of(language)} ${theme.name.of('en')} ${theme.tags.join(' ')}',
      );
      return words.every(text.contains);
    }).toList();
    return found..sort(_order(query.sort));
  }

  Comparator<CatalogTheme> _order(ThemeSort sort) => switch (sort) {
    ThemeSort.popular => (a, b) => b.downloads.compareTo(a.downloads),
    ThemeSort.newest => (a, b) => (b.publishedAt ?? _epoch).compareTo(a.publishedAt ?? _epoch),
    ThemeSort.trending => (a, b) {
      final (ra, rb) = (_trendRank(a), _trendRank(b));
      return ra != rb ? ra.compareTo(rb) : b.downloads.compareTo(a.downloads);
    },
  };

  late final Map<String, int> _trendRanks = {
    for (final (rank, id) in trending.indexed) id: rank,
  };

  int _trendRank(CatalogTheme theme) => _trendRanks[theme.id] ?? trending.length;

  static final _epoch = DateTime.utc(2000);
}
