import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/kz_colors.dart';
import '../../../core/backend/backend.dart';
import '../../../core/platform/keyboard_bridge.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../statistics/application/statistics.dart';
import '../application/billing_providers.dart';
import '../data/billing_api.dart';
import 'unlock_options.dart';

/// Shown under the Premium screen in the `dev` flavor only: the simulation of the subscription's
/// life (lib/dev/, ADR-049). Nothing in production.
final premiumSimulationProvider = Provider<Widget?>((ref) => null);

/// Has every purchase checked again and says how many were confirmed (§12.3).
Future<void> restorePurchases(BuildContext context, WidgetRef ref) async {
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

/// What a subscription in [state] tells the user, with the date that matters; null when it no
/// longer gives anything (the offer is shown again).
String? plusStatus(AppLocalizations l10n, PlusSubscription subscription) {
  final date = DateFormat.yMMMMd(l10n.localeName).format(subscription.expiresAt.toLocal());
  return switch (subscription.state) {
    PlusState.active => l10n.plusRenews(date),
    PlusState.canceled => l10n.plusEnds(date),
    PlusState.gracePeriod => l10n.plusGrace(date),
    PlusState.onHold || PlusState.paused => l10n.plusOnHold,
    PlusState.pending => l10n.plusPending,
    PlusState.expired || PlusState.revoked => null,
  };
}

/// Keyzavia Plus (§11, §12.1, §14, ADR-050): its benefits, the monthly offer at Google Play's
/// price, the terms of the subscription, and for a subscriber where it stands.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(statisticsProvider).record('paywall_viewed');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final product = ref.watch(catalogProvider).value?.catalog.plus;
    final hasPlus = ref.watch(rightsProvider).hasPlus(DateTime.now());
    final subscription = ref.watch(plusSubscriptionProvider).value;
    final status = subscription == null ? null : plusStatus(l10n, subscription);
    final simulation = ref.watch(premiumSimulationProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.plusTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Header(subscribed: hasPlus),
          const SizedBox(height: 8),
          for (final (icon, benefit) in [
            (Icons.palette_outlined, l10n.plusBenefitThemes),
            (Icons.text_fields_rounded, l10n.plusBenefitFonts),
            (Icons.emoji_emotions_outlined, l10n.plusBenefitStickers),
            (Icons.music_note_outlined, l10n.plusBenefitSounds),
            (Icons.block_rounded, l10n.plusBenefitNoAds),
            (Icons.brush_outlined, l10n.plusBenefitStudio),
            (Icons.auto_awesome_outlined, l10n.plusBenefitNew),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon, color: context.brand.premium),
              title: Text(benefit),
            ),
          const SizedBox(height: 8),
          if (status != null)
            Card(
              child: ListTile(
                leading: Icon(
                  hasPlus ? Icons.verified_rounded : Icons.info_outline_rounded,
                  color: hasPlus ? context.brand.accent : null,
                ),
                title: Text(hasPlus ? l10n.plusActive : l10n.plusTitle),
                subtitle: Text(status),
              ),
            )
          else if (hasPlus)
            Card(
              child: ListTile(
                leading: Icon(Icons.verified_rounded, color: context.brand.accent),
                title: Text(l10n.plusActive),
              ),
            )
          else if (product != null)
            _Offer(product)
          else
            Text(l10n.plusUnavailable, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(l10n.plusTerms, style: text.bodySmall),
          const SizedBox(height: 8),
          // Something to manage at Google Play: not once it has ended.
          if (status != null && product != null)
            TextButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                if (!await ref.read(keyboardBridgeProvider).openSubscription(product.storeId)) {
                  messenger.showSnackBar(SnackBar(content: Text(l10n.plusManageFailed)));
                }
              },
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(l10n.plusManage),
            ),
          TextButton.icon(
            onPressed: () => restorePurchases(context, ref),
            icon: const Icon(Icons.restore_rounded),
            label: Text(l10n.restorePurchases),
          ),
          ?simulation,
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.subscribed});

  final bool subscribed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final premium = context.brand.premium;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [premium.withValues(alpha: 0.25), premium.withValues(alpha: 0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Icon(Icons.workspace_premium_rounded, size: 40, color: premium),
          Text(l10n.plusTitle, style: text.headlineSmall),
          Text(subscribed ? l10n.plusActive : l10n.plusTagline, style: text.bodyLarge),
        ],
      ),
    );
  }
}

/// The monthly offer at the store's price; nothing to buy while the store does not sell it.
class _Offer extends ConsumerWidget {
  const _Offer(this.product);

  final CatalogProduct product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final price = ref.watch(storePriceProvider(product));
    final busy = ref.watch(purchaseControllerProvider).contains(product.storeId);
    return switch (price) {
      AsyncData(value: final price?) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(l10n.plusPerMonth(price), style: text.titleLarge, textAlign: TextAlign.center),
          FilledButton.icon(
            onPressed: busy
                ? null
                : () async {
                    await buyProduct(context, ref, product);
                    // A pending payment changes no right: its state is read again all the same.
                    ref.invalidate(plusSubscriptionProvider);
                  },
            icon: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.workspace_premium_rounded),
            label: Text(l10n.plusSubscribe),
          ),
          if (ref.watch(billingStoreProvider).simulated)
            Text(l10n.simulatedPurchase, style: text.bodySmall, textAlign: TextAlign.center),
        ],
      ),
      AsyncData() || AsyncError() => Text(l10n.plusUnavailable, textAlign: TextAlign.center),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}
