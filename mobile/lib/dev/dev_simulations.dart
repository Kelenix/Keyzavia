import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/misc.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase/supabase.dart';

import '../core/backend/backend.dart';
import '../core/storage/preferences.dart';
import '../features/ads/application/ads_providers.dart';
import '../features/billing/application/billing_providers.dart';
import '../features/billing/data/billing_store.dart';
import '../features/billing/presentation/premium_screen.dart';
import '../features/catalog/domain/catalog.dart';
import 'plus_simulation.dart';

/// The local simulations of Google Play and AdMob (ADR-008, ADR-043, ADR-046, ADR-049). Only `main.dart`
/// (flavor `dev`) imports this file: the production build has none of it.
final List<Override> devSimulations = [
  billingStoreProvider.overrideWith(
    (ref) => MockBillingStore(ref.watch(backendProvider), ref.watch(preferencesProvider)),
  ),
  premiumSimulationProvider.overrideWithValue(const PlusSimulation()),
  // Test ads never reach our server: the server's AdMob simulation sends it the signed callback.
  rewardCallbackProvider.overrideWith(
    (ref) => (theme) async {
      final server = ref.read(backendProvider) ?? (throw const ServerUnavailable());
      await server.client.functions.invoke('mock-admob/reward', body: {'theme': theme});
    },
  ),
];

/// Google Play, simulated: no payment. The server's simulation (`mock-play`) issues a signed
/// purchase token, which `purchase-verify` then checks like a real one; for Keyzavia Plus, it
/// also plays the subscription's life and sends Google's notifications ([simulate]).
class MockBillingStore implements BillingStore {
  MockBillingStore(this._backend, this._preferences);

  final Backend? _backend;
  final SharedPreferencesWithCache _preferences;
  final _updates = StreamController<List<StorePurchase>>.broadcast();

  /// What this "Google account" owns, by product: Google Play's own memory, for restoring.
  static const _key = 'mock.purchases';

  Map<String, String> get _owned =>
      (jsonDecode(_preferences.getString(_key) ?? '{}') as Map).cast<String, String>();

  /// How the next subscription is paid: `paid`, `pending` or `declined`, chosen in the
  /// Premium screen's simulation panel.
  String payment = 'paid';

  @override
  bool get simulated => true;

  @override
  Stream<List<StorePurchase>> get purchases => _updates.stream;

  /// The reference price of the back-office stands in for the store's.
  @override
  Future<Map<String, String>> prices(Iterable<CatalogProduct> products) async => {
    for (final product in products)
      if (product.referencePriceMicros case final micros?)
        product.storeId: NumberFormat.simpleCurrency(
          name: product.referenceCurrency,
        ).format(micros / 1000000),
  };

  @override
  Future<void> buy(CatalogProduct product, {required String accountId}) async {
    final server = _backend ?? (throw const ServerUnavailable());
    await server.ensureSession();
    final payment = product.isSubscription ? this.payment : 'paid';
    final FunctionResponse response;
    try {
      response = await server.client.functions.invoke(
        'mock-play',
        body: {'productId': product.storeId, 'payment': payment},
      );
    } on FunctionException catch (error) {
      if (error.status != 402) rethrow;
      // The card was declined: Google Play reports a failed purchase.
      _updates.add([StorePurchase(productId: product.storeId, status: StorePurchaseStatus.failed)]);
      return;
    }
    final token = (response.data as Map<String, Object?>)['purchaseToken']! as String;
    await _preferences.setString(_key, jsonEncode({..._owned, product.storeId: token}));
    _updates.add([
      StorePurchase(
        productId: product.storeId,
        token: token,
        status: payment == 'pending' ? StorePurchaseStatus.pending : StorePurchaseStatus.purchased,
      ),
    ]);
  }

  /// Plays [event] in the life of the subscription to [product] (`mock-play/event`): the store
  /// changes it, then sends Google's notification to the server. False when there is no such
  /// subscription or the event cannot happen in its state.
  Future<bool> simulate(CatalogProduct product, String event) async {
    final server = _backend ?? (throw const ServerUnavailable());
    final token = _owned[product.storeId];
    if (token == null) return false;
    await server.ensureSession();
    try {
      await server.client.functions.invoke(
        'mock-play/event',
        body: {'purchaseToken': token, 'event': event},
      );
      return true;
    } on FunctionException catch (error) {
      if (error.status == 409 || error.status == 404) return false;
      rethrow;
    }
  }

  @override
  Future<List<StorePurchase>> owned() async => [
    for (final MapEntry(key: productId, value: token) in _owned.entries)
      StorePurchase(productId: productId, token: token, status: StorePurchaseStatus.purchased),
  ];

  @override
  Future<void> complete(StorePurchase purchase) async {}
}
