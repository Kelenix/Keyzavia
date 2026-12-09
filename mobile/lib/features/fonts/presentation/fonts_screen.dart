import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/section_header.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/presentation/catalog_widgets.dart';
import '../../content/application/keyboard_content.dart';
import '../../content/presentation/content_widgets.dart';
import '../../keyboard/application/keyboard_providers.dart';

/// Fonts (INTAKE §10, §11), in two kinds kept apart: the font of Keyzavia's own keys, and styled
/// Unicode text the keyboard can write in other apps, with its limits.
class FontsScreen extends ConsumerWidget {
  const FontsScreen({super.key});

  /// "Keyzavia" in each style of the keyboard's Aa button (KeyboardView, Inc-6).
  static List<(String, String)> _styles(AppLocalizations l10n) => [
    (l10n.styleBold, '𝐊𝐞𝐲𝐳𝐚𝐯𝐢𝐚'),
    (l10n.styleItalic, '𝐾𝑒𝑦𝑧𝑎𝑣𝑖𝑎'),
    (l10n.styleScript, '𝒦ℯ𝓎𝓏𝒶𝓋𝒾𝒶'),
    (l10n.styleCircled, 'Ⓚⓔⓨⓩⓐⓥⓘⓐ'),
    (l10n.styleMono, '𝙺𝚎𝚢𝚣𝚊𝚟𝚒𝚊'),
    (l10n.styleDouble, '𝕂𝕖𝕪𝕫𝕒𝕧𝕚𝕒'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final fonts = ref.watch(catalogProvider).value?.catalog.fonts ?? const <CatalogFont>[];
    final keyFont = ref.watch(keyboardSettingsProvider).value?.keyFont;
    void use(CatalogFont? font) =>
        runContentAction(context, () => ref.read(keyboardContentProvider).useFont(font));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fontsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          SectionHeader(l10n.keyFontSection),
          _Hint(l10n.keyFontHint),
          ContentChoiceTile(
            title: l10n.themeFont,
            selected: keyFont == null,
            onChoose: () => use(null),
          ),
          for (final font in fonts)
            ContentChoiceTile(
              item: font,
              title: font.family,
              subtitle: font.preview == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                          child: SizedBox(
                            height: 64,
                            child: AspectRatio(aspectRatio: 3, child: CatalogImage(font.preview)),
                          ),
                        ),
                      ),
                    ),
              selected: keyFont == font.slug,
              onChoose: () => use(font),
            ),
          SectionHeader(l10n.styledTextSection),
          _Hint(l10n.styledTextHint),
          for (final (name, sample) in _styles(l10n))
            ListTile(
              title: Text(sample, style: text.titleLarge),
              subtitle: Text(name),
            ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}
