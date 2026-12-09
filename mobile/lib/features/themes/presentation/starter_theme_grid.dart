import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../application/theme_providers.dart';
import '../domain/starter_theme.dart';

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
                  _ThemeTile(
                    width: width,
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
                  for (final theme in themes)
                    _ThemeTile(
                      width: width,
                      label: theme.name(language),
                      selected: selected == theme.slug,
                      onTap: () => onSelected(theme),
                      preview: Image.asset(StarterTheme.thumbnailOf(theme.slug), fit: BoxFit.cover),
                    ),
                ],
              );
            },
          ),
        );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.width,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.preview,
    this.hint,
  });

  final double width;
  final String label;
  final String? hint;
  final bool selected;
  final VoidCallback onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = selected ? theme.colorScheme.primary : context.brand.cardBorder;
    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        selected: selected,
        label: hint == null ? label : '$label, $hint',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.smallRadius),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                  border: Border.all(color: border, width: selected ? 3 : 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.smallRadius - 4),
                  child: AspectRatio(aspectRatio: 540 / 351, child: preview),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 18, color: theme.colorScheme.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
