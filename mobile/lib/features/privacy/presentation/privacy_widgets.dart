import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../application/privacy_provider.dart';

/// The keyboard's three privacy promises (INTAKE §19), shown at onboarding and in Privacy.
class PrivacyPromises extends StatelessWidget {
  const PrivacyPromises({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        for (final (icon, text) in [
          (Icons.phone_android_rounded, l10n.privacyPromiseLocal),
          (Icons.lock_rounded, l10n.privacyPromiseNothingKept),
          (Icons.cloud_off_rounded, l10n.privacyPromiseOffline),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: KzColors.freshMint),
            title: Text(text),
          ),
      ],
    );
  }
}

/// "Under 18 / 18 or over" (ADR-015).
class AgeGroupSelector extends ConsumerWidget {
  const AgeGroupSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ageGroup = ref.watch(privacyProvider).ageGroup;
    return SegmentedButton<AgeGroup>(
      emptySelectionAllowed: true,
      showSelectedIcon: false,
      selected: {?ageGroup},
      onSelectionChanged: (selection) {
        if (selection.isNotEmpty) ref.read(privacyProvider.notifier).setAgeGroup(selection.first);
      },
      segments: [
        ButtonSegment(value: AgeGroup.minor, label: Text(l10n.ageMinor)),
        ButtonSegment(value: AgeGroup.adult, label: Text(l10n.ageAdult)),
      ],
    );
  }
}

/// Consent to usage statistics (H9), offered to adults only (ADR-024).
class StatisticsConsentTile extends ConsumerWidget {
  const StatisticsConsentTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final privacy = ref.watch(privacyProvider);
    return switch (privacy.ageGroup) {
      null => const SizedBox.shrink(),
      AgeGroup.minor => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.shield_rounded),
        title: Text(l10n.statisticsMinor),
      ),
      AgeGroup.adult => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.statisticsTitle),
        subtitle: Text(l10n.statisticsBody),
        value: privacy.statistics,
        onChanged: ref.read(privacyProvider.notifier).setStatistics,
      ),
    };
  }
}
