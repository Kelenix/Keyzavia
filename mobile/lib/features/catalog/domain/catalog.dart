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

  late final Map<String, CatalogTheme> _byId = {for (final theme in themes) theme.id: theme};
  late final Map<String, CatalogTheme> _bySlug = {for (final theme in themes) theme.slug: theme};

  CatalogTheme? theme(String slug) => _bySlug[slug];
  CatalogTheme? themeById(String id) => _byId[id];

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
    final words = _fold(query.text).split(' ').where((word) => word.isNotEmpty).toList();
    final found = themes.where((theme) {
      if (query.category != null && theme.category != query.category) return false;
      if (query.access == AccessFilter.free && !theme.isFree) return false;
      if (query.access == AccessFilter.premium && theme.isFree) return false;
      if (words.isEmpty) return true;
      // Name in the user's language and in English, and keywords.
      final text = _fold(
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

  static const _accents = {
    'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
    'î': 'i', 'ï': 'i', 'í': 'i', 'ì': 'i', 'ô': 'o', 'ö': 'o', 'ó': 'o', 'ò': 'o', 'ù': 'u', //
    'û': 'u', 'ü': 'u', 'ú': 'u', 'ÿ': 'y', 'œ': 'oe', 'æ': 'ae', '-': ' ', '_': ' ',
  };

  /// Lower case without accents, so that "Été" finds "ete".
  static String _fold(String text) =>
      text.toLowerCase().split('').map((char) => _accents[char] ?? char).join().trim();
}
