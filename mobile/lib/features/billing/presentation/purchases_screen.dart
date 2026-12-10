import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/kz_colors.dart';
import '../../../core/backend/backend.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/section_header.dart';
import '../../catalog/application/catalog_providers.dart';
import '../application/billing_providers.dart';
import 'unlock_options.dart';

/// « Mes achats » (§14): the removal of ads, what rewarded videos unlocked, the purchases made,
/// and restoring them on a new phone.
class PurchasesScreen extends ConsumerWidget {
  const PurchasesScreen({super.key});

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      message = l10n.restoredCount(await ref.read(purchaseControllerProvider.notifier).restore());
    } on Object catch (error) {
      message = isOffline(error) ? l10n.offlineDownload : l10n.errorGeneric;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final rights = ref.watch(rightsProvider);
    final catalog = ref.watch(catalogProvider).value?.catalog;
    final removeAds = catalog?.removeAds;
    final purchases = ref.watch(purchasesProvider);
    String time(DateTime date) => DateFormat.E(l10n.localeName).add_Hm().format(date.toLocal());
    return Scaffold(
      appBar: AppBar(title: Text(l10n.purchasesTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(purchasesProvider.future),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            if (rights.adFree(now))
              ListTile(
                leading: Icon(Icons.verified_rounded, color: context.brand.accent),
                title: Text(l10n.adsRemoved),
              )
            else if (removeAds != null)
              Card(
                margin: const EdgeInsets.all(16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Text(l10n.removeAdsTitle, style: text.titleMedium),
                      Text(l10n.removeAdsHint),
                      BuyButton(
                        removeAds,
                        primary: true,
                        busy: ref.watch(purchaseControllerProvider).contains(removeAds.storeId),
                      ),
                    ],
                  ),
                ),
              ),
            if (rights.rewards(now) case final rewards when rewards.isNotEmpty) ...[
              SectionHeader(l10n.rewardsActive),
              for (final reward in rewards)
                ListTile(
                  leading: const Icon(Icons.smart_display_outlined),
                  title: Text(catalog?.theme(reward.slug!)?.name.of(language) ?? reward.slug!),
                  subtitle: Text(l10n.unlockedUntil(time(reward.until!))),
                ),
            ],
            SectionHeader(l10n.purchasesTitle),
            switch (purchases) {
              AsyncData(value: final list?) when list.isEmpty => ListTile(
                title: Text(l10n.purchasesEmpty),
              ),
              AsyncData(value: final list?) => Column(
                children: [
                  for (final purchase in list)
                    ListTile(
                      leading: const Icon(Icons.shopping_bag_outlined),
                      title: Text(purchase.name.of(language)),
                      subtitle: Text(
                        [
                          DateFormat.yMMMd(l10n.localeName).format(purchase.purchasedAt.toLocal()),
                          ?switch (purchase.state) {
                            'refunded' || 'revoked' => l10n.purchaseRefunded,
                            'cancelled' => l10n.purchaseCancelled,
                            _ => null,
                          },
                          if (purchase.simulated) l10n.simulated,
                        ].join(' · '),
                      ),
                    ),
                ],
              ),
              AsyncData() => ListTile(title: Text(l10n.offlineDownload)),
              AsyncError() => ListTile(title: Text(l10n.errorGeneric)),
              _ => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: OutlinedButton.icon(
                onPressed: () => _restore(context, ref),
                icon: const Icon(Icons.restore_rounded),
                label: Text(l10n.restorePurchases),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(l10n.restoreHint, style: text.bodySmall, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}
