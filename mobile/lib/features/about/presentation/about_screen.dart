import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/platform/keyboard_bridge.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/kz_wordmark.dart';

/// Version and legal information (INTAKE §11 « À propos »).
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final version = ref.watch(platformInfoProvider).version;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          SvgPicture.asset('assets/branding/icon.svg', height: 72, excludeFromSemantics: true),
          const SizedBox(height: 16),
          const Center(child: KzWordmark(height: 32)),
          const SizedBox(height: 8),
          Text(
            l10n.aboutVersion(version),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 32),
          Text(l10n.aboutOriginal, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: Text(l10n.aboutLicenses),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showLicensePage(
              context: context,
              applicationName: l10n.appName,
              applicationVersion: version,
              applicationIcon: Padding(
                padding: const EdgeInsets.all(12),
                child: SvgPicture.asset('assets/branding/icon.svg', height: 48),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
