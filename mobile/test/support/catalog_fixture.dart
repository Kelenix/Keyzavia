import 'package:keyzavia/features/catalog/domain/catalog.dart';

/// Rows as the server returns them (catalog_repository.dart): four themes in three categories,
/// two sticker packs, three fonts and two sounds; one of each kind is premium.
Map<String, Object?> catalogRows({DateTime? fetchedAt}) {
  Map<String, Object?> theme(
    String id,
    String slug,
    Map<String, String> name, {
    required String category,
    String access = 'free',
    int downloads = 0,
    String published = '2026-11-01T10:00:00Z',
    List<String> tags = const [],
  }) => {
    'id': id,
    'slug': slug,
    'name': name,
    'description': {'en': 'About $slug', 'fr': 'À propos de $slug'},
    'tags': tags,
    'access_type': access,
    'version': 1,
    'size_bytes': 120000,
    'license': 'Keyzavia original',
    'published_at': published,
    'download_count': downloads,
    'category': {'slug': category},
    'assets': [
      {'kind': 'thumbnail', 'path': 'themes/$slug/v1/thumbnail.png', 'version': 1},
      {'kind': 'preview', 'path': 'themes/$slug/v1/preview.png', 'version': 1},
    ],
  };
  return {
    'fetchedAt': (fetchedAt ?? DateTime.utc(2026, 12, 9, 8)).toIso8601String(),
    'categories': [
      {
        'slug': 'nature',
        'name': {'en': 'Nature', 'fr': 'Nature'},
        'icon': 'park',
      },
      {
        'slug': 'love',
        'name': {'en': 'Love', 'fr': 'Amour'},
        'icon': 'favorite',
      },
      {
        'slug': 'neon',
        'name': {'en': 'Neon', 'fr': 'Néon'},
        'icon': 'bolt',
      },
    ],
    'themes': [
      theme(
        't1',
        'sakura-breeze',
        {'en': 'Sakura Breeze', 'fr': 'Brise de sakura'},
        category: 'nature',
        downloads: 50,
        tags: ['flower', 'spring'],
      ),
      theme(
        't2',
        'tropical-summer',
        {'en': 'Tropical Summer', 'fr': 'Été tropical'},
        category: 'nature',
        downloads: 10,
        published: '2026-12-01T10:00:00Z',
        tags: ['beach'],
      ),
      theme(
        't3',
        'neon-night',
        {'en': 'Neon Night', 'fr': 'Nuit néon'},
        category: 'neon',
        access: 'premium',
        downloads: 100,
        published: '2026-10-01T10:00:00Z',
        tags: ['glow'],
      ),
      theme(
        't4',
        'pink-love',
        {'en': 'Pink Love', 'fr': 'Amour rose'},
        category: 'love',
        downloads: 30,
        published: '2026-11-20T10:00:00Z',
        tags: ['heart'],
      ),
    ],
    'collections': [
      {
        'slug': 'holidays',
        'kind': 'seasonal',
        'name': {'en': 'Holidays', 'fr': 'Fêtes'},
        'description': {'en': 'For the end of the year'},
        'items': [
          {'theme_id': 't2', 'position': 1},
          {'theme_id': 't4', 'position': 0},
          {'theme_id': null, 'position': 2},
        ],
      },
    ],
    'trends': [
      {'theme_id': 't4', 'recent_downloads': 12},
      {'theme_id': 't2', 'recent_downloads': 5},
    ],
    'sticker_packs': [
      {
        'id': 'p1',
        'slug': 'keyzavia-moods',
        'name': {'en': 'Keyzavia Moods', 'fr': 'Humeurs Keyzavia'},
        'description': {'en': 'Faces for every mood'},
        'access_type': 'free',
        'cover_path': 'stickers/keyzavia-moods/cover.png',
        'stickers': [
          {'size_bytes': 4000},
          {'size_bytes': 6000},
        ],
      },
      {
        'id': 'p2',
        'slug': 'hello-words',
        'name': {'en': 'Hello Words'},
        'description': {'en': 'Greetings'},
        'access_type': 'premium',
        'cover_path': null,
        'stickers': [
          {'size_bytes': 5000},
        ],
      },
    ],
    'fonts': [
      {
        'id': 'f1',
        'slug': 'inter',
        'family': 'Inter',
        'access_type': 'free',
        'is_bundled': true,
        'size_bytes': 0,
        'preview_path': null,
        'license': 'OFL-1.1',
      },
      {
        'id': 'f2',
        'slug': 'comfortaa',
        'family': 'Comfortaa',
        'access_type': 'free',
        'is_bundled': false,
        'size_bytes': 2000,
        'preview_path': 'fonts/comfortaa/preview.png',
        'license': 'OFL-1.1',
      },
      {
        'id': 'f3',
        'slug': 'orbitron',
        'family': 'Orbitron',
        'access_type': 'premium',
        'is_bundled': false,
        'size_bytes': 3000,
        'preview_path': null,
        'license': 'OFL-1.1',
      },
    ],
    'sounds': [
      {
        'id': 's1',
        'slug': 'bubble',
        'name': {'en': 'Bubble', 'fr': 'Bulle'},
        'access_type': 'free',
        'size_bytes': 300,
        'duration_ms': 80,
      },
      {
        'id': 's2',
        'slug': 'crystal',
        'name': {'en': 'Crystal', 'fr': 'Cristal'},
        'access_type': 'premium',
        'size_bytes': 400,
        'duration_ms': 120,
      },
    ],
  };
}

Catalog testCatalog({DateTime? fetchedAt}) => Catalog.fromJson(catalogRows(fetchedAt: fetchedAt));
