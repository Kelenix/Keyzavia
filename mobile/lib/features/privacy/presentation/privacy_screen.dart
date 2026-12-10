import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/section_header.dart';
import '../../ads/application/ads_providers.dart';
import '../../keyboard/presentation/keyboard_status_card.dart';
import 'privacy_widgets.dart';

/// Consents and data (INTAKE §11 « Confidentialité »).
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyScreenTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: PrivacyPromises()),
          SectionHeader(l10n.ageQuestion),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: AgeGroupSelector()),
          SectionHeader(l10n.statisticsSection),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: StatisticsConsentTile(),
          ),
          if (ref.watch(privacyOptionsRequiredProvider).value ?? false)
            ListTile(
              leading: const Icon(Icons.campaign_outlined),
              title: Text(l10n.adChoices),
              subtitle: Text(l10n.adChoicesSubtitle),
              onTap: ref.read(adsReadyProvider.notifier).showChoices,
            ),
          SectionHeader(l10n.learningSection),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: Text(l10n.forgetWords),
            subtitle: Text(l10n.learningBody),
            onTap: () => confirmForgetLearnedWords(context, ref),
          ),
        ],
      ),
    );
  }
}
