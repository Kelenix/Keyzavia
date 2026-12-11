import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/backend/backend.dart';
import '../../../core/storage/installation.dart';
import '../../../core/storage/preferences.dart';
import '../../billing/application/billing_providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../../keyboard/domain/keyboard_settings.dart';
import '../../privacy/application/privacy_provider.dart';
import '../data/account_api.dart';

final accountApiProvider = Provider<AccountApi>((ref) => AccountApi(ref.watch(backendProvider)));

/// The e-mail of the account this phone is signed in to; null without an account.
class AccountNotifier extends Notifier<String?> {
  @override
  String? build() {
    final api = ref.watch(accountApiProvider);
    final changes = api.changes.listen((_) => state = api.email, onError: (Object _) {});
    ref.onDispose(changes.cancel);
    return api.email;
  }

  AccountApi get _api => ref.read(accountApiProvider);

  Future<CodePurpose> requestCode(String address, String language) =>
      _api.requestCode(address.trim(), language);

  /// Checks the code. Signing in to an existing account brings its favorites and settings
  /// together with this phone's (ADR-055).
  Future<void> verify(String address, String code, CodePurpose purpose) async {
    final done = await _api.verify(address.trim(), code.trim(), purpose);
    state = _api.email;
    if (done == CodePurpose.signIn) await ref.read(accountSyncProvider).joined();
  }

  Future<void> signOut() async {
    await _api.signOut();
    state = null;
    await ref.read(accountSyncProvider).left();
  }

  /// Erases the account, or the anonymous user's data, on the server (ADR-054); the phone then
  /// starts again as a new installation.
  Future<void> delete() async {
    await _api.delete();
    state = null;
    await ref.read(installationProvider.notifier).renew();
    await ref.read(accountSyncProvider).left();
  }
}

final accountProvider = NotifierProvider<AccountNotifier, String?>(AccountNotifier.new);

/// Keeps the user's favorite themes, keyboard settings and privacy choices on the server in step
/// with the phone, which is the reference (ADR-055). A change is sent at once; offline, it is
/// marked and sent at the next start. One operation at a time, in order.
class AccountSync {
  AccountSync(this._ref);

  final Ref _ref;
  Future<void> _queue = Future.value();
  Timer? _settingsTimer;

  /// True while a change waits to be sent (true at first, so that a first start sends all).
  static const _favoritesKey = 'sync.favorites';
  static const _settingsKey = 'sync.settings';

  /// The user and the choices last recorded: a new user records them again.
  static const _privacyKey = 'sync.privacy';

  AccountApi get _api => _ref.read(accountApiProvider);
  SharedPreferencesWithCache get _preferences => _ref.read(preferencesProvider);

  Future<T> _run<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  /// At start-up: what could not be sent before.
  Future<void> start() => _run(() async {
    if (_preferences.getBool(_favoritesKey) ?? true) await _send(_favoritesKey, _pushFavorites);
    if (_preferences.getBool(_settingsKey) ?? true) await _send(_settingsKey, _pushSettings);
    await _pushPrivacy();
  });

  Future<void> favoritesChanged() => _run(() => _send(_favoritesKey, _pushFavorites));

  /// Settings move in small steps (a slider): sent once they rest for two seconds.
  void settingsChanged() {
    unawaited(_preferences.setBool(_settingsKey, true));
    _settingsTimer?.cancel();
    _settingsTimer = Timer(
      const Duration(seconds: 2),
      () => _run(() => _send(_settingsKey, _pushSettings)),
    );
  }

  Future<void> privacyChanged() => _run(_pushPrivacy);

  /// Signed in to an account that existed: both sets of favorites are kept, the account's
  /// keyboard settings are applied if it has some, and the phone's purchases go to the account.
  Future<void> joined() => _run(() async {
    final favorites = _ref.read(favoritesProvider);
    await _ref.read(favoritesProvider.notifier).replaceAll({
      ...favorites,
      ...await _api.favorites(),
    });
    final settings = await _api.settings();
    if (settings != null) {
      await _ref
          .read(keyboardSettingsProvider.notifier)
          .change((current) => KeyboardSettings.fromJson(settings, current.languages.first));
    }
    await _pushPrivacy();
    await _ref.read(purchaseControllerProvider.notifier).restore();
  });

  /// Signed out, or data deleted: a new anonymous user, with this phone's settings and privacy
  /// choices but not the account's favorites. The rights follow the phone's purchases again.
  Future<void> left() => _run(() async {
    await _ref.read(favoritesProvider.notifier).replaceAll(const {});
    await _send(_settingsKey, _pushSettings);
    await _pushPrivacy();
    await _ref.read(purchaseControllerProvider.notifier).restore();
  });

  /// Marks [key], sends, then clears it. Offline it stays marked; a change the server refuses
  /// is dropped (the next change sends everything again).
  Future<void> _send(String key, Future<void> Function() push) async {
    await _preferences.setBool(key, true);
    try {
      await push();
    } on Object catch (error) {
      if (isOffline(error)) return;
    }
    await _preferences.setBool(key, false);
  }

  Future<void> _pushFavorites() async {
    final ids = _ref.read(favoritesProvider);
    final catalog = _ref.read(catalogProvider).value?.catalog;
    // A theme withdrawn from the catalog is no longer on the server.
    await _api.saveFavorites(catalog == null ? ids : {...catalog.themesOf(ids).map((t) => t.id)});
  }

  Future<void> _pushSettings() async =>
      _api.saveSettings((await _ref.read(keyboardSettingsProvider.future)).toJson());

  Future<void> _pushPrivacy() async {
    final privacy = _ref.read(privacyProvider);
    final age = privacy.ageGroup;
    if (age == null) return;
    try {
      final signature = '${await _api.userId()}|${age.name}|${privacy.statistics}';
      if (_preferences.getString(_privacyKey) == signature) return;
      await _api.savePrivacy(
        adult: age == AgeGroup.adult,
        statistics: privacy.statistics,
        policy: privacyPolicyVersion,
      );
      await _preferences.setString(_privacyKey, signature);
    } on Object catch (_) {
      // Offline or refused: recorded again at the next start.
    }
  }

  void dispose() => _settingsTimer?.cancel();
}

/// Kept alive by the app's shell from the start.
final accountSyncProvider = Provider<AccountSync>((ref) {
  final sync = AccountSync(ref);
  ref
    ..onDispose(sync.dispose)
    ..listen(favoritesProvider, (_, _) => sync.favoritesChanged())
    ..listen(privacyProvider, (_, _) => sync.privacyChanged())
    ..listen(keyboardSettingsProvider, (previous, next) {
      if (previous?.value != null && next.value != previous!.value) sync.settingsChanged();
    });
  unawaited(sync.start());
  return sync;
});
