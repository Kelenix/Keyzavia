import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/section_header.dart';
import '../../themes/application/theme_providers.dart';
import '../../themes/domain/starter_theme.dart';
import '../../themes/presentation/starter_theme_grid.dart';

/// My themes (INTAKE §11). For now the themes bundled in the app; downloaded and created themes
/// join them with the catalog (Inc-5) and the Studio (Inc-7).
class MyThemesScreen extends ConsumerWidget {
  const MyThemesScreen({super.key});

  Future<void> _apply(BuildContext context, WidgetRef ref, StarterTheme? theme) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(appliedThemeProvider.notifier).apply(theme);
      messenger.showSnackBar(SnackBar(content: Text(l10n.themeApplied)));
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navMyThemes)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          SectionHeader(l10n.includedThemes),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StarterThemeGrid(
              selected: ref.watch(appliedThemeProvider),
              onSelected: (theme) => _apply(context, ref, theme),
            ),
          ),
        ],
      ),
    );
  }
}
