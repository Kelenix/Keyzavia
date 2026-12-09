import 'dart:convert';

import '../../../core/text/fold.dart';

/// The categories of INTAKE §10, in the order of the Unicode list (`assets/emoji/emoji.txt`).
enum EmojiGroup { smileys, people, animals, food, travel, activities, objects, symbols, flags }

/// An emoji and its skin tone variants.
class Emoji {
  const Emoji(this.value, this.group, [this.variants = const []]);

  final String value;
  final EmojiGroup group;
  final List<String> variants;
}

/// The emojis shared by the app and the keyboard (`assets/emoji`, made by `npm run emoji`), with
/// their names and keywords.
class EmojiCatalog {
  EmojiCatalog._(this.emojis, this._names, this._search);

  /// [list] is `emoji.txt`; [names] are `<language>.txt` files, the phone's language first.
  factory EmojiCatalog.parse(String list, List<String> names) {
    final emojis = <Emoji>[];
    EmojiGroup? group;
    for (final line in _lines(list)) {
      if (line.startsWith('@')) {
        group = EmojiGroup.values.byName(line.substring(1));
      } else {
        final [value, ...variants] = line.split(' ');
        emojis.add(Emoji(value, group!, variants));
      }
    }
    final shownNames = <String, String>{};
    final search = <String, String>{};
    // The phone's language last, so that its names win; both languages can be searched.
    for (final file in names.reversed) {
      for (final line in _lines(file)) {
        final [emoji, name, ...keywords] = line.split('\t');
        shownNames[emoji] = name;
        search[emoji] = '${search[emoji] ?? ''} $name ${keywords.join(' ').replaceAll('|', ' ')}';
      }
    }
    return EmojiCatalog._(emojis, shownNames, {
      for (final MapEntry(:key, :value) in search.entries) key: foldText(value),
    });
  }

  static const folder = 'assets/emoji';

  final List<Emoji> emojis;
  final Map<String, String> _names;
  final Map<String, String> _search;

  late final Map<String, Emoji> _byValue = {
    for (final emoji in emojis) ...{emoji.value: emoji, for (final v in emoji.variants) v: emoji},
  };

  List<Emoji> of(EmojiGroup group) => [...emojis.where((emoji) => emoji.group == group)];

  /// The emoji a value or one of its variants belongs to.
  Emoji? find(String value) => _byValue[value];

  /// A variant has the name of its emoji.
  String nameOf(String value) => _names[find(value)?.value ?? value] ?? '';

  /// Emojis whose name or keywords hold every word of [query]; names starting with it first.
  List<Emoji> search(String query) {
    final words = foldText(query).split(' ').where((word) => word.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    final found = emojis.where((emoji) => words.every((_search[emoji.value] ?? '').contains));
    bool named(Emoji emoji) => foldText(nameOf(emoji.value)).startsWith(words.first);
    return [...found.where(named), ...found.where((emoji) => !named(emoji))];
  }

  /// Without what the phone cannot draw: emojis newer than its font would show as boxes.
  EmojiCatalog only(Set<String> drawable) => EmojiCatalog._(
    [
      for (final emoji in emojis)
        if (drawable.contains(emoji.value))
          Emoji(emoji.value, emoji.group, [...emoji.variants.where(drawable.contains)]),
    ],
    _names,
    _search,
  );

  /// Every value, variants included, to check what the phone can draw.
  List<String> get values => [
    ...emojis.expand((emoji) => [emoji.value, ...emoji.variants]),
  ];

  static Iterable<String> _lines(String text) =>
      const LineSplitter().convert(text).where((line) => line.isNotEmpty && !line.startsWith('#'));
}
