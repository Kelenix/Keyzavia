import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../account/application/account_providers.dart';

/// Profile (INTAKE §11), with the optional account (ADR-052).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            (
              Icons.account_circle_outlined,
              l10n.accountTitle,
              ref.watch(accountProvider) ?? l10n.accountSubtitle,
              Routes.account,
            ),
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
