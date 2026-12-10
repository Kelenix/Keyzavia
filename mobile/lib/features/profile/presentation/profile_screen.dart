import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';

/// Profile (INTAKE §11). The optional account arrives with Inc-11.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navProfile)),
      body: ListView(
        children: [
          ListTile(
            leading: Icon(Icons.workspace_premium_rounded, color: context.brand.premium),
            title: Text(l10n.plusTitle),
            subtitle: Text(l10n.plusSubtitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(Routes.premium),
          ),
          for (final (icon, title, subtitle, route) in [
            (Icons.keyboard_rounded, l10n.keyboardTitle, l10n.keyboardSubtitle, Routes.keyboard),
            (
              Icons.shopping_bag_outlined,
              l10n.purchasesTitle,
              l10n.purchasesSubtitle,
              Routes.purchases,
            ),
            (Icons.shield_outlined, l10n.privacyScreenTitle, l10n.privacySubtitle, Routes.privacy),
            (Icons.help_outline_rounded, l10n.supportTitle, l10n.supportSubtitle, Routes.support),
            (Icons.info_outline_rounded, l10n.aboutTitle, l10n.aboutSubtitle, Routes.about),
          ])
            ListTile(
              leading: Icon(icon),
              title: Text(title),
              subtitle: Text(subtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.go(route),
            ),
        ],
      ),
    );
  }
}
