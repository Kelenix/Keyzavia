import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/storage/preferences.dart';
import '../../catalog/domain/catalog.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../../statistics/application/statistics.dart';
import '../data/billing_api.dart';
import '../data/billing_store.dart';
import '../domain/rights.dart';

/// Google Play; the `dev` entry point puts the local simulation in its place (ADR-008).
final billingStoreProvider = Provider<BillingStore>((ref) => PlayBillingStore());

final billingApiProvider = Provider<BillingApi>((ref) => BillingApi(ref.watch(backendProvider)));

/// The user's rights, kept on the phone for offline use and handed to the keyboard (ADR-044).
class RightsNotifier extends Notifier<Rights> {
  static const _key = 'billing.rights';

  @override
  Rights build() {
    final token = ref.watch(preferencesProvider).getString(_key);
    final rights = token == null ? const Rights() : Rights.fromToken(token);
    // When a rewarded video's day ends, every screen asking about rights is told again.
    if (rights.nextChange(DateTime.now()) case final change?) {
      final timer = Timer(change.difference(DateTime.now()), ref.invalidateSelf);
      ref.onDispose(timer.cancel);
    }
    return rights;
  }

  Future<void> save(String token) async {
    await ref.read(preferencesProvider).setString(_key, token);
    await ref.read(keyboardFilesProvider).writeRights(token);
    ref.invalidateSelf();
  }

  /// Asks the server again; offline, the saved rights stay.
  Future<void> refresh() async {
    try {
      await save(await ref.read(billingApiProvider).rights());
    } on Object catch (error) {
      if (!isOffline(error)) rethrow;
    }
  }
}

final rightsProvider = NotifierProvider<RightsNotifier, Rights>(RightsNotifier.new);

enum PurchaseOutcome { purchased, pending, cancelled, failed, offline }

/// Buying and restoring (§14): the store takes the payment, the server checks it with the store
/// and grants the rights, then the store is told it was handled. Listens to the store from the
/// app's start, so that a payment completed later (a pending one) is never lost. Its state: the
/// products being bought.
class PurchaseController extends Notifier<Set<String>> {
  final _waiting = <String, Completer<PurchaseOutcome>>{};

  @override
  Set<String> build() {
    final subscription = ref.watch(billingStoreProvider).purchases.listen((purchases) {
      for (final purchase in purchases) {
        unawaited(_handle(purchase));
      }
    });
    ref.onDispose(subscription.cancel);
    return const {};
  }

  Future<PurchaseOutcome> buy(CatalogProduct product) async {
    ref.read(statisticsProvider).record('purchase_started', {'product_id': product.storeId});
    final waiting = _waiting[product.storeId] = Completer();
    state = {...state, product.storeId};
    try {
      final accountId = await ref.read(billingApiProvider).accountId();
      await ref.read(billingStoreProvider).buy(product, accountId: accountId);
      return await waiting.future;
    } on Object catch (error) {
      return isOffline(error) ? PurchaseOutcome.offline : PurchaseOutcome.failed;
    } finally {
      _waiting.remove(product.storeId);
      state = {...state}..remove(product.storeId);
    }
  }

  /// Has every purchase the store still holds checked again (new phone, reinstall) and returns
  /// how many were confirmed. Also run at start-up: it completes a purchase interrupted before
  /// the server confirmed it (Google refunds one left unacknowledged for 3 days).
  Future<int> restore() async {
    var restored = 0;
    for (final purchase in await ref.read(billingStoreProvider).owned()) {
      if (await _handle(purchase) == PurchaseOutcome.purchased) restored++;
    }
    await ref.read(rightsProvider.notifier).refresh();
    return restored;
  }

  Future<PurchaseOutcome> _handle(StorePurchase purchase) async {
    final outcome = switch (purchase.status) {
      // Checked all the same: the server keeps a pending subscription, which Google's
      // notification then completes without the app (ADR-048).
      StorePurchaseStatus.pending => await _verify(purchase),
      StorePurchaseStatus.failed => PurchaseOutcome.failed,
      StorePurchaseStatus.cancelled => PurchaseOutcome.cancelled,
      StorePurchaseStatus.purchased => await _verify(purchase),
    };
    final waiting = _waiting[purchase.productId];
    if (waiting != null && !waiting.isCompleted) waiting.complete(outcome);
    return outcome;
  }

  Future<PurchaseOutcome> _verify(StorePurchase purchase) async {
    final store = ref.read(billingStoreProvider);
    try {
      final token = await ref.read(billingApiProvider).verify(purchase.productId, purchase.token);
      await ref.read(rightsProvider.notifier).save(token);
      await store.complete(purchase);
      return PurchaseOutcome.purchased;
    } on PurchasePending {
      return PurchaseOutcome.pending;
    } on PurchaseRejected {
      return PurchaseOutcome.failed;
    } on Object catch (error) {
      return isOffline(error) ? PurchaseOutcome.offline : PurchaseOutcome.failed;
    }
  }
}

final purchaseControllerProvider = NotifierProvider<PurchaseController, Set<String>>(
  PurchaseController.new,
);

/// The price of a product in the user's currency, from the store (§12.2: never written in the
/// app); null when the store does not sell it.
final storePriceProvider = FutureProvider.autoDispose.family<String?, CatalogProduct>(
  (ref, product) async =>
      (await ref.watch(billingStoreProvider).prices([product]))[product.storeId],
);

/// The user's purchases for « Mes achats »; null offline. Read again whenever the rights change
/// (a purchase made or restored).
final purchasesProvider = FutureProvider.autoDispose<List<PurchaseRecord>?>((ref) async {
  ref.watch(rightsProvider);
  try {
    return await ref.watch(billingApiProvider).purchases();
  } on Object catch (error) {
    if (isOffline(error)) return null;
    rethrow;
  }
});

/// The user's Keyzavia Plus subscription for the Premium screen; null offline or if they never
/// subscribed. Read again whenever the rights change.
final plusSubscriptionProvider = FutureProvider.autoDispose<PlusSubscription?>((ref) async {
  ref.watch(rightsProvider);
  try {
    return await ref.watch(billingApiProvider).subscription();
  } on Object catch (error) {
    if (isOffline(error)) return null;
    rethrow;
  }
});

/// At start-up: the saved rights are renewed and interrupted purchases completed. Offline, the
/// saved rights stay in force until their own end.
final billingStartupProvider = FutureProvider<void>((ref) async {
  try {
    // Also starts listening to the store, for good (the controller is kept alive).
    await ref.read(purchaseControllerProvider.notifier).restore();
  } on Object catch (error) {
    if (!isOffline(error)) rethrow;
  }
});
