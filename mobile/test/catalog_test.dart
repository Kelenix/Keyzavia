import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/features/catalog/data/catalog_repository.dart';
import 'package:keyzavia/features/catalog/domain/catalog.dart';

import 'support/catalog_fixture.dart';

void main() {
  final catalog = testCatalog();
  List<String> slugs(ThemeQuery query, [String language = 'en']) =>
      catalog.find(query, language).map((theme) => theme.slug).toList();

  test('reads the server rows', () {
    final neon = catalog.theme('neon-night')!;
    expect(neon.access, ContentAccess.premium);
    expect(neon.isFree, isFalse);
    expect(neon.category, 'neon');
    expect(neon.thumbnail, 'themes/neon-night/v1/thumbnail.png');
    expect(neon.preview, 'themes/neon-night/v1/preview.png');
    expect(neon.name.of('fr'), 'Nuit néon');
    expect(neon.description.of('it'), 'About neon-night'); // English when not translated.
    expect(catalog.themeById('t1')!.slug, 'sakura-breeze');
    // Ordered by position, items without a theme left out.
    expect(catalog.collections.single.themeIds, ['t4', 't2']);
    expect(catalog.fetchedAt, DateTime.utc(2026, 12, 9, 8));
  });

  test('reads sticker packs, fonts and sounds, and copies saved before them', () {
    final moods = catalog.stickerPacks.first;
    expect((moods.kind, moods.count, moods.sizeBytes), (ContentKind.stickerPack, 2, 10000));
    expect(moods.thumbnail, 'stickers/keyzavia-moods/cover.png');
    expect(catalog.stickerPacks.last.access, ContentAccess.premium);
    final inter = catalog.fonts.first;
    expect((inter.isBundled, inter.name.of('fr')), (true, 'Inter'));
    expect(catalog.sounds.last.duration, const Duration(milliseconds: 120));
    expect(catalog.sounds.first.name.of('fr'), 'Bulle');

    final old = catalogRows()
      ..removeWhere((key, _) => ['sticker_packs', 'fonts', 'sounds'].contains(key));
    final before = Catalog.fromJson(old);
    expect([...before.stickerPacks, ...before.fonts, ...before.sounds], isEmpty);
    expect(before.themes, hasLength(4));
  });

  test('an access type unknown to this version is never taken for free', () {
    expect(ContentAccess.parse('lifetime'), ContentAccess.premium);
    expect(ContentAccess.parse('purchase'), ContentAccess.purchase);
  });

  test('searches names in the language of the phone and in English, and keywords', () {
    expect(slugs(const ThemeQuery(text: 'ete'), 'fr'), ['tropical-summer']); // Accents ignored.
    expect(slugs(const ThemeQuery(text: 'ÉTÉ trop'), 'fr'), ['tropical-summer']);
    expect(slugs(const ThemeQuery(text: 'tropical'), 'fr'), ['tropical-summer']);
    expect(slugs(const ThemeQuery(text: 'flower')), ['sakura-breeze']);
    expect(slugs(const ThemeQuery(text: 'nothing like this')), isEmpty);
  });

  test('filters by category and by free or premium', () {
    expect(slugs(const ThemeQuery(category: 'nature')), ['sakura-breeze', 'tropical-summer']);
    expect(slugs(const ThemeQuery(access: AccessFilter.premium)), ['neon-night']);
    expect(slugs(const ThemeQuery(access: AccessFilter.free)), hasLength(3));
    expect(slugs(const ThemeQuery(category: 'neon', access: AccessFilter.free)), isEmpty);
  });

  test('sorts by popularity, novelty or trend', () {
    expect(slugs(const ThemeQuery()), [
      'neon-night',
      'sakura-breeze',
      'pink-love',
      'tropical-summer',
    ]);
    expect(slugs(const ThemeQuery(sort: ThemeSort.newest)), [
      'tropical-summer',
      'pink-love',
      'sakura-breeze',
      'neon-night',
    ]);
    // Trending themes first, then the others by popularity.
    expect(slugs(const ThemeQuery(sort: ThemeSort.trending)), [
      'pink-love',
      'tropical-summer',
      'neon-night',
      'sakura-breeze',
    ]);
  });

  test('popular categories come first', () {
    expect(catalog.popularCategories.map((c) => c.slug), ['neon', 'nature', 'love']);
  });

  test('the query keeps or clears the category', () {
    const query = ThemeQuery(category: 'love', text: 'pink');
    expect(query.copyWith(text: '').category, 'love');
    expect(query.copyWith(category: () => null).category, isNull);
  });

  group('saved copy', () {
    late Directory folder;
    setUp(() async => folder = await Directory.systemTemp.createTemp('catalog'));
    tearDown(() => folder.delete(recursive: true));

    test('is read back, and ignored when missing or damaged', () async {
      final file = File('${folder.path}/catalog.json');
      final repository = CatalogRepository(backend: null, cacheFile: file);
      expect(await repository.cached(), isNull);

      file.writeAsStringSync(jsonEncode(catalogRows()));
      expect((await repository.cached())!.themes, hasLength(4));

      file.writeAsStringSync('{"themes": [{"id": 1}]}');
      expect(await repository.cached(), isNull);
    });
  });
}
