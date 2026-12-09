import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/features/emoji/domain/emoji_catalog.dart';

/// The real files of assets/emoji (npm run emoji).
void main() {
  String read(String file) => File('${EmojiCatalog.folder}/$file').readAsStringSync();
  final catalog = EmojiCatalog.parse(read('emoji.txt'), [read('fr.txt'), read('en.txt')]);

  test('every category of INTAKE §10 is filled, in order', () {
    for (final group in EmojiGroup.values) {
      expect(catalog.of(group), isNotEmpty, reason: group.name);
    }
    expect(catalog.emojis.first.value, '😀');
    expect(catalog.of(EmojiGroup.flags).map((emoji) => emoji.value), contains('🇫🇷'));
  });

  test('skin tones are variants named after their emoji', () {
    final thumbsUp = catalog.find('👍')!;
    expect(thumbsUp.variants, hasLength(5));
    expect(catalog.find(thumbsUp.variants.last), same(thumbsUp));
    expect(catalog.nameOf(thumbsUp.variants.first), 'pouce vers le haut');
  });

  test('searches names and keywords in French and English, without accents', () {
    expect(catalog.search('pizza').first.value, '🍕');
    expect(catalog.search('coeur rouge').map((emoji) => emoji.value), contains('❤️'));
    expect(catalog.search('thumbs').map((emoji) => emoji.value), contains('👍'));
    expect(catalog.search('  '), isEmpty);
  });

  test('what the phone cannot draw is left out, variants included', () {
    final drawable = {'😀', '👍', '👍🏻'};
    final shown = catalog.only(drawable);
    expect(shown.emojis.map((emoji) => emoji.value), ['😀', '👍']);
    expect(shown.find('👍')!.variants, ['👍🏻']);
    expect(catalog.values, containsAll(drawable));
  });
}
