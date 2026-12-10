import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/backend/backend.dart';
import '../features/billing/application/billing_providers.dart';
import '../features/catalog/application/catalog_providers.dart';
import '../l10n/app_localizations.dart';
import 'dev_simulations.dart';

/// Events of a subscription's life that the simulated store plays (`mock-play/event`, ADR-049).
const _events = [
  'renew',
  'payment_declined',
  'hold',
  'recover',
  'cancel',
  'restart',
  'expire',
  'pay',
  'abandon',
  'refund',
  'revoke',
];

/// Under the Premium screen, in the `dev` flavor only: how the next subscription is paid, and
/// each event of its life played as Google Play would, notification to the server included.
class PlusSimulation extends ConsumerStatefulWidget {
  const PlusSimulation({super.key});

  @override
  ConsumerState<PlusSimulation> createState() => _PlusSimulationState();
}

class _PlusSimulationState extends ConsumerState<PlusSimulation> {
  bool _busy = false;

  MockBillingStore get _store => ref.read(billingStoreProvider) as MockBillingStore;

  Future<void> _play(String event) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final product = ref.read(catalogProvider).value?.catalog.plus;
    if (product == null) return;
    setState(() => _busy = true);
    String? message;
    try {
      if (await _store.simulate(product, event)) {
        // The server has the notification: the app reads the rights again, as at start-up.
        await ref.read(rightsProvider.notifier).refresh();
        ref.invalidate(plusSubscriptionProvider);
      } else {
        message = l10n.simInvalid;
      }
    } on Object catch (error) {
      message = isOffline(error) ? l10n.offlineDownload : l10n.errorGeneric;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (message == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(top: 24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              spacing: 8,
              children: [
                const Icon(Icons.science_outlined),
                Expanded(child: Text(l10n.simTitle, style: text.titleSmall)),
              ],
            ),
            Text(l10n.simNextPayment, style: text.labelLarge),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                for (final payment in const ['paid', 'pending', 'declined'])
                  ButtonSegment(value: payment, label: Text(l10n.simPayment(payment))),
              ],
              selected: {_store.payment},
              onSelectionChanged: (selected) => setState(() => _store.payment = selected.single),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final event in _events)
                  OutlinedButton(
                    onPressed: _busy ? null : () => _play(event),
                    child: Text(l10n.simEvent(event)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
