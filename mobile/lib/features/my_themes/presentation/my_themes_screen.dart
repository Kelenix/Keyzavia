import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';

class MyThemesScreen extends StatelessWidget {
  const MyThemesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navMyThemes)),
      body: EmptyState(
        icon: Icons.keyboard_rounded,
        title: l10n.emptyTitle,
        message: l10n.myThemesEmptyMessage,
      ),
    );
  }
}
