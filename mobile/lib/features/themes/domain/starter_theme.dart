import 'dart:convert';

/// A free theme bundled in the app so that the first theme can be chosen offline (ADR-023).
/// The files are copied from the demo catalog by infrastructure/scripts/demo/generate-demo.mjs.
class StarterTheme {
  const StarterTheme({required this.slug, required this.names, required this.files, this.sound});

  static const folder = 'assets/starter-themes';

  /// The keyboard's own default follows the phone: [lightDefault] by day, [darkDefault] at night.
  static const lightDefault = 'pure-white';
  static const darkDefault = 'graphite';

  final String slug;
  final Map<String, String> names;

  /// Files of the theme folder, `theme.json` included.
  final List<String> files;

  /// Key sound of the theme, in [folder]/sounds.
  final String? sound;

  String name(String languageCode) => names[languageCode] ?? names['en'] ?? slug;

  static String thumbnailOf(String slug) => '$folder/$slug/thumbnail.png';

  static List<StarterTheme> parseAll(String json) => [
    for (final theme in (jsonDecode(json) as List).cast<Map<String, Object?>>())
      StarterTheme(
        slug: theme['slug']! as String,
        names: (theme['name']! as Map).cast<String, String>(),
        files: (theme['files']! as List).cast<String>(),
        sound: theme['sound'] as String?,
      ),
  ];
}
