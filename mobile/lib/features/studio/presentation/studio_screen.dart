import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../content/presentation/content_widgets.dart';
import '../../themes/application/theme_providers.dart';
import '../../themes/presentation/theme_tile.dart';
import '../application/studio_providers.dart';
import '../domain/studio_theme.dart';
import 'studio_editor_screen.dart';

/// The Create tab: the user's themes, and a new one within the free limit (H6).
class StudioScreen extends ConsumerWidget {
  const StudioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final themes = ref.watch(studioThemesProvider).value;
    final limit = ref.watch(studioLimitsProvider).themes;
    void create() => themes != null && themes.length >= limit
        ? showStudioLimit(context, limit)
        : context.push(Routes.studioNew);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navCreate)),
      floatingActionButton: themes == null || themes.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: create,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.studioCreate),
            ),
      body: switch (themes) {
        null => const Center(child: CircularProgressIndicator()),
        [] => EmptyState(
          icon: Icons.palette_rounded,
          title: l10n.studioIntroTitle,
          message: l10n.studioIntro,
          action: FilledButton.icon(
            onPressed: create,
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.studioCreate),
          ),
        ),
        _ => ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 96 + MediaQuery.paddingOf(context).bottom),
          children: [
            // Keyzavia Plus has no limit to count against.
            if (limit < StudioLimits.plus.themes)
              Text(
                l10n.studioCount(themes.length, limit),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 12),
            StudioThemeGrid(themes, onTap: (theme) => context.push(Routes.studioOf(theme.id))),
          ],
        ),
      },
    );
  }
}

/// Themes made in the Studio as tiles, with their picture and a delete button.
class StudioThemeGrid extends ConsumerWidget {
  const StudioThemeGrid(this.themes, {super.key, required this.onTap});

  final List<StudioTheme> themes;
  final ValueChanged<StudioTheme> onTap;

  Future<void> _delete(BuildContext context, WidgetRef ref, StudioTheme theme) async {
    final l10n = AppLocalizations.of(context);
    if (!await confirmDelete(context, l10n.studioDeleteConfirm(theme.name)) || !context.mounted) {
      return;
    }
    await runContentAction(
      context,
      () => ref.read(studioThemesProvider.notifier).delete(theme),
      done: l10n.themeDeleted,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final applied = ref.watch(appliedThemeProvider);
    final folders = ref.watch(studioRepositoryProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 16,
          children: [
            for (final theme in themes)
              SizedBox(
                width: width,
                child: ThemeTile(
                  label: theme.name,
                  selected: applied == theme.appliedKey,
                  preview: Image.file(
                    File('${folders.folderOf(theme.id).path}/${StudioTheme.pictureFile}'),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) =>
                        const ColoredBox(color: Colors.black12, child: Icon(Icons.palette_rounded)),
                  ),
                  onTap: () => onTap(theme),
                  onDelete: () => _delete(context, ref, theme),
                  deleteTooltip: l10n.delete,
                ),
              ),
          ],
        );
      },
    );
  }
}
