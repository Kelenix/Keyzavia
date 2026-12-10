import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../catalog/domain/catalog.dart';

enum StorePurchaseStatus { pending, purchased, failed, cancelled }

/// A purchase the store reports, new or restored.
class StorePurchase {
  const StorePurchase({
    required this.productId,
    required this.status,
    this.token = '',
    this.details,
  });

  final String productId;
  final StorePurchaseStatus status;

  /// Google Play's purchase token, which the server checks.
  final String token;

  /// The plugin's own record, handed back to it once the purchase is dealt with.
  final PurchaseDetails? details;
}

/// The store that sells the products: Google Play, or its local simulation in the `dev` flavor
/// only (ADR-008: lib/dev/ is never imported by the production entry point).
abstract interface class BillingStore {
  /// True for the simulation: the screens say that no real payment is made.
  bool get simulated;

  /// Every purchase the store reports: bought now, restored, pending or failed.
  Stream<List<StorePurchase>> get purchases;

  /// Prices in the user's currency, as the store formats them, by product id: for Keyzavia Plus,
  /// the price of a month. Products the store does not know are left out (and then not offered).
  Future<Map<String, String>> prices(Iterable<CatalogProduct> products);

  /// Opens the store's purchase dialog; the outcome arrives through [purchases]. [accountId]
  /// links the purchase to this installation without revealing the user (Google's fraud checks).
  Future<void> buy(CatalogProduct product, {required String accountId});

  /// Every purchase the store still holds for this Google account (restoring purchases).
  Future<List<StorePurchase>> owned();

  /// Tells the store this purchase was handled (the server already acknowledged it).
  Future<void> complete(StorePurchase purchase);
}

/// Google Play Billing through the official plugin.
class PlayBillingStore implements BillingStore {
  PlayBillingStore([InAppPurchase? plugin]) : _plugin = plugin ?? InAppPurchase.instance;

  final InAppPurchase _plugin;
  final _details = <String, ProductDetails>{};

  @override
  bool get simulated => false;

  @override
  late final Stream<List<StorePurchase>> purchases = _plugin.purchaseStream.map(
    (list) => list.map(_wrap).toList(),
  );

  static StorePurchase _wrap(PurchaseDetails purchase) => StorePurchase(
    productId: purchase.productID,
    token: purchase.verificationData.serverVerificationData,
    details: purchase,
    status: switch (purchase.status) {
      PurchaseStatus.pending => StorePurchaseStatus.pending,
      PurchaseStatus.purchased || PurchaseStatus.restored => StorePurchaseStatus.purchased,
      PurchaseStatus.error => StorePurchaseStatus.failed,
      PurchaseStatus.canceled => StorePurchaseStatus.cancelled,
    },
  );

  @override
  Future<Map<String, String>> prices(Iterable<CatalogProduct> products) async {
    final wanted = {for (final product in products) product.storeId}..removeAll(_details.keys);
    if (wanted.isNotEmpty && await _plugin.isAvailable()) {
      final response = await _plugin.queryProductDetails(wanted);
      // A subscription comes once per offer: its base plan (no offer id) is the one sold.
      for (final details in response.productDetails) {
        if (details is! GooglePlayProductDetails ||
            details.subscriptionIndex == null ||
            details.productDetails.subscriptionOfferDetails![details.subscriptionIndex!].offerId ==
                null) {
          _details[details.id] = details;
        }
      }
    }
    return {
      for (final product in products)
        if (_details[product.storeId] case final details?) product.storeId: details.price,
    };
  }

  @override
  Future<void> buy(CatalogProduct product, {required String accountId}) async {
    await prices([product]);
    final details = _details[product.storeId];
    if (details == null) throw StateError('product ${product.storeId} is not on sale');
    await _plugin.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details, applicationUserName: accountId),
    );
  }

  @override
  Future<List<StorePurchase>> owned() async {
    if (!await _plugin.isAvailable()) return const [];
    final response = await _plugin
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
        .queryPastPurchases();
    return response.pastPurchases.map(_wrap).toList();
  }

  @override
  Future<void> complete(StorePurchase purchase) async {
    if (purchase.details case final details? when details.pendingCompletePurchase) {
      await _plugin.completePurchase(details);
    }
  }
}
