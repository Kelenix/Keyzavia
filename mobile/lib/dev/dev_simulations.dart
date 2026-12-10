import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/misc.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/backend/backend.dart';
import '../core/storage/preferences.dart';
import '../features/ads/application/ads_providers.dart';
import '../features/billing/application/billing_providers.dart';
import '../features/billing/data/billing_store.dart';
import '../features/catalog/domain/catalog.dart';

/// The local simulations of Google Play and AdMob (ADR-008, ADR-043, ADR-046). Only `main.dart`
/// (flavor `dev`) imports this file: the production build has none of it.
final List<Override> devSimulations = [
  billingStoreProvider.overrideWith(
    (ref) => MockBillingStore(ref.watch(backendProvider), ref.watch(preferencesProvider)),
  ),
  // Test ads never reach our server: the server's AdMob simulation sends it the signed callback.
  rewardCallbackProvider.overrideWith(
    (ref) => (theme) async {
      final server = ref.read(backendProvider) ?? (throw const ServerUnavailable());
      await server.client.functions.invoke('mock-admob/reward', body: {'theme': theme});
    },
  ),
];

/// Google Play, simulated: no payment. The server's simulation (`mock-play`) issues a signed
/// purchase token, which `purchase-verify` then checks like a real one.
class MockBillingStore implements BillingStore {
  MockBillingStore(this._backend, this._preferences);

  final Backend? _backend;
  final SharedPreferencesWithCache _preferences;
  final _updates = StreamController<List<StorePurchase>>.broadcast();

  /// What this "Google account" owns, by product: Google Play's own memory, for restoring.
  static const _key = 'mock.purchases';

  Map<String, String> get _owned =>
      (jsonDecode(_preferences.getString(_key) ?? '{}') as Map).cast<String, String>();

  @override
  bool get simulated => true;

  @override
  Stream<List<StorePurchase>> get purchases => _updates.stream;

  /// The reference price of the back-office stands in for the store's.
  @override
  Future<Map<String, String>> prices(Iterable<CatalogProduct> products) async => {
    for (final product in products)
      if (product.referencePriceMicros case final micros? when !product.isSubscription)
        product.storeId: NumberFormat.simpleCurrency(
          name: product.referenceCurrency,
        ).format(micros / 1000000),
  };

  @override
  Future<void> buy(CatalogProduct product, {required String accountId}) async {
    final server = _backend ?? (throw const ServerUnavailable());
    await server.ensureSession();
    final response = await server.client.functions.invoke(
      'mock-play',
      body: {'productId': product.storeId},
    );
    final token = (response.data as Map<String, Object?>)['purchaseToken']! as String;
    await _preferences.setString(_key, jsonEncode({..._owned, product.storeId: token}));
    _updates.add([
      StorePurchase(
        productId: product.storeId,
        token: token,
        status: StorePurchaseStatus.purchased,
      ),
    ]);
  }

  @override
  Future<List<StorePurchase>> owned() async => [
    for (final MapEntry(key: productId, value: token) in _owned.entries)
      StorePurchase(productId: productId, token: token, status: StorePurchaseStatus.purchased),
  ];

  @override
  Future<void> complete(StorePurchase purchase) async {}
}
