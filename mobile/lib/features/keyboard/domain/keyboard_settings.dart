/// Keyboard settings chosen in the app. The keyboard reads them from `settings.json`
/// (contract in docs/keyboard.md, same rules as KeyboardSettings.kt): every field is optional and
/// a missing or invalid value keeps its default.
class KeyboardSettings {
  const KeyboardSettings({
    required this.languages,
    this.heightScale = 1,
    this.soundEnabled = false,
    this.soundVolume = 0.5,
    this.soundId,
    this.keyFont,
    this.vibrationEnabled = true,
    this.vibrationIntensity,
    this.suggestions = true,
    this.autocorrect = true,
    this.autoCapitalize = true,
    this.doubleSpacePeriod = true,
    this.learning = true,
  });

  /// The phone's language first when supported, then the others.
  factory KeyboardSettings.defaults(String deviceLanguage) {
    final first = supportedLanguages.contains(deviceLanguage) ? deviceLanguage : 'en';
    return KeyboardSettings(
      languages: [first, ...supportedLanguages.where((language) => language != first)],
    );
  }

  factory KeyboardSettings.fromJson(Object? json, String deviceLanguage) {
    final defaults = KeyboardSettings.defaults(deviceLanguage);
    if (json is! Map<String, Object?>) return defaults;
    final sound = _object(json['sound']);
    final vibration = _object(json['vibration']);
    final languages = [
      ...{
        for (final code in json['languages'] is List ? json['languages']! as List : const [])
          if (supportedLanguages.contains(code)) code as String,
      },
    ];
    return KeyboardSettings(
      languages: languages.isEmpty ? defaults.languages : languages,
      heightScale: _ratio(json, 'heightScale', minHeight, maxHeight) ?? 1,
      soundEnabled: _flag(sound, 'enabled', false),
      soundVolume: _ratio(sound, 'volume', 0, 1) ?? 0.5,
      soundId: _slug(sound, 'id'),
      keyFont: _slug(json, 'keyFont'),
      vibrationEnabled: _flag(vibration, 'enabled', true),
      vibrationIntensity: _ratio(vibration, 'intensity', 0, 1),
      suggestions: _flag(json, 'suggestions', true),
      autocorrect: _flag(json, 'autocorrect', true),
      autoCapitalize: _flag(json, 'autoCapitalize', true),
      doubleSpacePeriod: _flag(json, 'doubleSpacePeriod', true),
      learning: _flag(json, 'learning', true),
    );
  }

  static const supportedLanguages = ['en', 'fr', 'it'];
  static const minHeight = 0.8;
  static const maxHeight = 1.3;

  /// Enabled languages, in switching order; never empty.
  final List<String> languages;

  /// Key height multiplier, [minHeight] to [maxHeight].
  final double heightScale;
  final bool soundEnabled;
  final double soundVolume;

  /// Key sound chosen in Sounds (`sounds/<id>.wav`); null: the theme's own sound.
  final String? soundId;

  /// Font of the keys chosen in Fonts (`fonts/<slug>.ttf`); null: the theme's own font.
  final String? keyFont;
  final bool vibrationEnabled;

  /// Null until the user sets it: the keyboard then uses the theme's intensity.
  final double? vibrationIntensity;
  final bool suggestions;
  final bool autocorrect;
  final bool autoCapitalize;
  final bool doubleSpacePeriod;
  final bool learning;

  Map<String, Object?> toJson() => {
    'languages': languages,
    'heightScale': heightScale,
    'sound': {'enabled': soundEnabled, 'volume': soundVolume, 'id': ?soundId},
    'keyFont': ?keyFont,
    'vibration': {'enabled': vibrationEnabled, 'intensity': ?vibrationIntensity},
    'suggestions': suggestions,
    'autocorrect': autocorrect,
    'autoCapitalize': autoCapitalize,
    'doubleSpacePeriod': doubleSpacePeriod,
    'learning': learning,
  };

  /// Turns a language on or off; the last enabled language stays on.
  KeyboardSettings withLanguage(String language, {required bool enabled}) {
    final next = enabled
        ? {...languages, language}.toList()
        : languages.where((code) => code != language).toList();
    return next.isEmpty ? this : copyWith(languages: next);
  }

  KeyboardSettings copyWith({
    List<String>? languages,
    double? heightScale,
    bool? soundEnabled,
    double? soundVolume,
    String? Function()? soundId,
    String? Function()? keyFont,
    bool? vibrationEnabled,
    double? vibrationIntensity,
    bool? suggestions,
    bool? autocorrect,
    bool? autoCapitalize,
    bool? doubleSpacePeriod,
    bool? learning,
  }) {
    return KeyboardSettings(
      languages: languages ?? this.languages,
      heightScale: heightScale ?? this.heightScale,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      soundVolume: soundVolume ?? this.soundVolume,
      soundId: soundId == null ? this.soundId : soundId(),
      keyFont: keyFont == null ? this.keyFont : keyFont(),
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      vibrationIntensity: vibrationIntensity ?? this.vibrationIntensity,
      suggestions: suggestions ?? this.suggestions,
      autocorrect: autocorrect ?? this.autocorrect,
      autoCapitalize: autoCapitalize ?? this.autoCapitalize,
      doubleSpacePeriod: doubleSpacePeriod ?? this.doubleSpacePeriod,
      learning: learning ?? this.learning,
    );
  }

  static Map<String, Object?> _object(Object? value) =>
      value is Map<String, Object?> ? value : const <String, Object?>{};

  static bool _flag(Map<String, Object?> json, String key, bool fallback) =>
      json[key] is bool ? json[key]! as bool : fallback;

  /// A slug as the catalog writes them (`a-z`, digits, dashes), else null.
  static String? _slug(Map<String, Object?> json, String key) =>
      json[key] is String && _slugPattern.hasMatch(json[key]! as String)
      ? json[key]! as String
      : null;

  static final _slugPattern = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

  static double? _ratio(Map<String, Object?> json, String key, double min, double max) =>
      json[key] is num ? (json[key]! as num).toDouble().clamp(min, max) : null;
}
