import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../ads/application/ads_providers.dart';
import '../../ads/domain/ads.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../application/billing_providers.dart';

/// Buys [product] and says how it went (§14). In the `dev` flavor no money is involved: the
/// simulated store asks first, so that a purchase is never mistaken for a real one.
Future<void> buyProduct(BuildContext context, WidgetRef ref, CatalogProduct product) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (ref.read(billingStoreProvider).simulated) {
    final language = Localizations.localeOf(context).languageCode;
    final price = await ref.read(storePriceProvider(product).future);
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.simulatePurchaseTitle),
        content: Text(
          '${l10n.productPrice(product.name.of(language), price ?? '')}\n\n'
          '${l10n.simulatedPurchase}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.simulateAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
  }
  final message = switch (await ref.read(purchaseControllerProvider.notifier).buy(product)) {
    PurchaseOutcome.purchased => l10n.purchaseDone,
    PurchaseOutcome.pending => l10n.purchasePending,
    PurchaseOutcome.failed => l10n.purchaseFailed,
    PurchaseOutcome.offline => l10n.offlineDownload,
    PurchaseOutcome.cancelled => null,
  };
  if (message == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// The ways to unlock a locked [item] (§12.2, §13): buying it alone or in a pack at the store's
/// price, for a theme open to it a free day after a rewarded video, and for premium content
/// Keyzavia Plus, which includes it.
class UnlockOptions extends ConsumerWidget {
  const UnlockOptions(this.item, {super.key});

  final Downloadable item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final item = this.item;
    final products = ref.watch(catalogProvider).value?.catalog.productsFor(item) ?? const [];
    final buying = ref.watch(purchaseControllerProvider);
    final rewarded =
        item is CatalogTheme &&
        item.rewardEligible &&
        item.access == ContentAccess.premium &&
        ref.watch(adUnitProvider(AdFormat.rewarded)) != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              children: [
                Icon(Icons.lock_rounded, color: context.brand.premium),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.access == ContentAccess.premium ? l10n.premiumIncluded : l10n.premium,
                    style: text.titleSmall,
                  ),
                ),
              ],
            ),
            for (final (index, product) in products.indexed)
              BuyButton(product, primary: index == 0, busy: buying.contains(product.storeId)),
            if (products.isEmpty) Text(l10n.notForSale, style: text.bodySmall),
            if (rewarded) _RewardButton(item),
            if (item.access == ContentAccess.premium)
              TextButton.icon(
                onPressed: () => context.push(Routes.premium),
                icon: const Icon(Icons.workspace_premium_rounded),
                label: Text(l10n.plusDiscover),
              ),
            if (products.isNotEmpty && ref.watch(billingStoreProvider).simulated)
              Text(l10n.simulatedPurchase, style: text.bodySmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// Buys [product] at the store's price; hidden while the store does not sell it.
class BuyButton extends ConsumerWidget {
  const BuyButton(this.product, {super.key, required this.primary, required this.busy});

  final CatalogProduct product;
  final bool primary;
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    // A store that does not sell the product yet shows no button rather than a made-up price.
    final price = ref.watch(storePriceProvider(product)).value;
    if (price == null) return const SizedBox.shrink();
    final label = Text(
      primary ? l10n.buyFor(price) : l10n.productPrice(product.name.of(language), price),
    );
    final icon = busy
        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : Icon(primary ? Icons.shopping_bag_rounded : Icons.inventory_2_outlined);
    void buy() => buyProduct(context, ref, product);
    return primary
        ? FilledButton.icon(onPressed: busy ? null : buy, icon: icon, label: label)
        : OutlinedButton.icon(onPressed: busy ? null : buy, icon: icon, label: label);
  }
}

class _RewardButton extends ConsumerWidget {
  const _RewardButton(this.theme);

  final CatalogTheme theme;

  Future<void> _watch(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await ref.read(rewardControllerProvider.notifier).watch(theme);
    final until = ref.read(rightsProvider).rightTo(theme.kind, theme.slug, DateTime.now())?.until;
    final message = switch (outcome) {
      RewardOutcome.unlocked when until != null => l10n.unlockedUntil(
        DateFormat.E(l10n.localeName).add_Hm().format(until.toLocal()),
      ),
      RewardOutcome.unlocked => null,
      RewardOutcome.waiting => l10n.rewardWaiting,
      RewardOutcome.notWatched => l10n.rewardNotWatched,
      RewardOutcome.unavailable => l10n.rewardUnavailable,
      RewardOutcome.offline => l10n.offlineDownload,
    };
    if (message == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final left = ref.watch(rewardsLeftProvider).value;
    final watching = ref.watch(rewardControllerProvider) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: watching || left == 0 ? null : () => _watch(context, ref),
          icon: watching
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.smart_display_outlined),
          label: Text(l10n.watchVideo),
        ),
        if (left != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.videosLeft(left),
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}
