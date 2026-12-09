import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../application/theme_providers.dart';
import '../domain/starter_theme.dart';
import 'theme_tile.dart';

/// The bundled themes, with "Automatic" (the keyboard's default) first. [selected] is a slug,
/// null for Automatic.
class StarterThemeGrid extends ConsumerWidget {
  const StarterThemeGrid({super.key, required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<StarterTheme?> onSelected;

  static const _spacing = 12.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return ref
        .watch(starterThemesProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Text(l10n.errorGeneric),
          data: (themes) => LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - _spacing) / 2;
              return Wrap(
                spacing: _spacing,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: width,
                    child: ThemeTile(
                      label: l10n.themeAutomatic,
                      hint: l10n.themeAutomaticHint,
                      selected: selected == null,
                      onTap: () => onSelected(null),
                      preview: Row(
                        children: [
                          for (final (slug, alignment) in [
                            (StarterTheme.lightDefault, Alignment.centerLeft),
                            (StarterTheme.darkDefault, Alignment.centerRight),
                          ])
                            Expanded(
                              child: Image.asset(
                                StarterTheme.thumbnailOf(slug),
                                fit: BoxFit.cover,
                                alignment: alignment,
                                height: double.infinity,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  for (final theme in themes)
                    SizedBox(
                      width: width,
                      child: ThemeTile(
                        label: theme.name(language),
                        selected: selected == theme.slug,
                        onTap: () => onSelected(theme),
                        preview: Image.asset(
                          StarterTheme.thumbnailOf(theme.slug),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
  }
}
