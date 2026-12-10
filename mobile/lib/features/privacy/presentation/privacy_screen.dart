import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/platform/keyboard_bridge.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/section_header.dart';
import '../../ads/application/ads_providers.dart';
import '../../keyboard/presentation/keyboard_status_card.dart';
import 'privacy_widgets.dart';

/// The privacy policy on the Keyzavia website (ADR-051), in the app's language.
Future<void> _openPolicy(BuildContext context, WidgetRef ref, String website) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = AppLocalizations.of(context).privacyPolicyFailed;
  final language = Localizations.localeOf(context).languageCode;
  if (!await ref.read(keyboardBridgeProvider).openUrl('$website/privacy.html?lang=$language')) {
    messenger.showSnackBar(SnackBar(content: Text(failed)));
  }
}

/// Consents and data (INTAKE §11 « Confidentialité »).
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final website = ref.watch(appConfigProvider).webUrl;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyScreenTitle)),
      body: ListView(
        padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: PrivacyPromises()),
          if (website.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.policy_outlined),
              title: Text(l10n.privacyPolicy),
              subtitle: Text(l10n.privacyPolicySubtitle),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => _openPolicy(context, ref, website),
            ),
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
