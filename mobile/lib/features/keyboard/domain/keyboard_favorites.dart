/// Emojis and stickers marked as favorites in the app; the keyboard shows them in its own tab
/// (`favorites.json`, contract in docs/keyboard.md). Most recently added first.
class KeyboardFavorites {
  const KeyboardFavorites({this.emojis = const [], this.stickers = const []});

  factory KeyboardFavorites.fromJson(Object? json) {
    List<String> list(String key) => [
      if (json is Map<String, Object?> && json[key] is List)
        for (final value in json[key]! as List)
          if (value is String) value,
    ];
    return KeyboardFavorites(emojis: list('emojis'), stickers: list('stickers'));
  }

  final List<String> emojis;

  /// `<pack slug>/<sticker slug>`.
  final List<String> stickers;

  Map<String, Object?> toJson() => {'emojis': emojis, 'stickers': stickers};

  KeyboardFavorites toggleEmoji(String emoji) =>
      KeyboardFavorites(emojis: _toggle(emojis, emoji), stickers: stickers);

  KeyboardFavorites toggleSticker(String sticker) =>
      KeyboardFavorites(emojis: emojis, stickers: _toggle(stickers, sticker));

  static List<String> _toggle(List<String> list, String value) =>
      list.contains(value) ? [...list.where((v) => v != value)] : [value, ...list];
}
