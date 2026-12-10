import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:supabase/supabase.dart';

import '../../../core/backend/backend.dart';
import '../../catalog/domain/catalog.dart';

/// The purchase is waiting for its payment (cash, slow bank transfer): no right yet.
class PurchasePending implements Exception {
  const PurchasePending();
}

/// The store does not confirm the purchase (cancelled, refunded, forged).
class PurchaseRejected implements Exception {
  const PurchaseRejected();
}

/// A purchase as « Mes achats » lists it.
class PurchaseRecord {
  PurchaseRecord.fromJson(Map<String, Object?> json)
    : name = LocalizedText.fromJson((json['product'] as Map<String, Object?>?)?['name']),
      state = json['state']! as String,
      purchasedAt = DateTime.parse(json['purchased_at']! as String),
      simulated = json['environment'] == 'mock';

  final LocalizedText name;

  /// `purchased`, `pending`, `cancelled`, `refunded` or `revoked`.
  final String state;
  final DateTime purchasedAt;

  /// Made in development with the simulated store (ADR-043): no money involved.
  final bool simulated;
}

/// States of a Keyzavia Plus subscription, as the server records them from Google Play (ADR-048).
enum PlusState {
  pending,
  active,
  gracePeriod,
  onHold,
  paused,
  canceled,
  expired,
  revoked
  ;

  static PlusState parse(Object? value) => switch (value) {
    'pending' => pending,
    'active' => active,
    'grace_period' => gracePeriod,
    'on_hold' => onHold,
    'paused' => paused,
    'canceled' => canceled,
    'revoked' => revoked,
    _ => expired,
  };
}

/// The user's Keyzavia Plus subscription, as the Premium screen shows it.
class PlusSubscription {
  PlusSubscription.fromJson(Map<String, Object?> json)
    : state = PlusState.parse(json['state']),
      expiresAt = DateTime.parse(json['expires_at']! as String),
      simulated = json['environment'] == 'mock';

  final PlusState state;

  /// Renewal date, end of the paid month or of the grace period.
  final DateTime expiresAt;
  final bool simulated;
}

/// The server's billing functions (ADR-043, ADR-044). Every right comes from them.
class BillingApi {
  const BillingApi(this.backend);

  final Backend? backend;

  Future<Backend> _server() async {
    final server = backend ?? (throw const ServerUnavailable());
    await server.ensureSession();
    return server;
  }

  /// A stable id of this user that reveals nothing about them, for Google's fraud checks.
  Future<String> accountId() async {
    final server = await _server();
    return '${sha256.convert(utf8.encode(server.client.auth.currentUser!.id))}';
  }

  /// The signed token of the user's current rights.
  Future<String> rights() async {
    final response = await (await _server()).client.functions.invoke('entitlements');
    return (response.data as Map<String, Object?>)['token']! as String;
  }

  /// Has the server check [purchaseToken] with Google Play, record it and grant its rights;
  /// returns the new rights token. Safe to repeat (restoring purchases does just that).
  Future<String> verify(String productId, String purchaseToken) async {
    final server = await _server();
    try {
      final response = await server.client.functions.invoke(
        'purchase-verify',
        body: {'productId': productId, 'purchaseToken': purchaseToken},
      );
      if (response.status == 202) throw const PurchasePending();
      return (response.data as Map<String, Object?>)['token']! as String;
    } on FunctionException catch (error) {
      if (error.status == 400 || error.status == 404 || error.status == 409) {
        throw const PurchaseRejected();
      }
      rethrow;
    }
  }

  /// Rewarded videos watched in the last 24 hours (H7: a daily limit applies).
  Future<int> rewardsToday() async {
    final server = await _server();
    final since = DateTime.now().toUtc().subtract(const Duration(hours: 24));
    final rows = await server.client
        .from('ad_rewards')
        .select('id')
        .gt('verified_at', since.toIso8601String());
    return rows.length;
  }

  /// The user's latest Keyzavia Plus subscription; null if they never subscribed.
  Future<PlusSubscription?> subscription() async {
    final server = await _server();
    final rows = await server.client
        .from('subscriptions')
        .select('state,expires_at,environment')
        .order('started_at', ascending: false)
        .limit(1);
    return rows.isEmpty ? null : PlusSubscription.fromJson(rows.single);
  }

  /// The user's purchases, newest first, for « Mes achats ».
  Future<List<PurchaseRecord>> purchases() async {
    final server = await _server();
    final rows = await server.client
        .from('purchases')
        .select('state,purchased_at,environment,product:products(name)')
        .order('purchased_at', ascending: false);
    return [for (final row in rows) PurchaseRecord.fromJson(row)];
  }
}
