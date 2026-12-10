import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/platform/keyboard_bridge.dart';
import '../../../core/storage/installation.dart';
import '../../account/application/account_providers.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../../privacy/application/privacy_provider.dart';
import '../data/statistics_api.dart';

final statisticsApiProvider = Provider<StatisticsApi>(
  (ref) => StatisticsApi(ref.watch(backendProvider)),
);

/// The app's statistics (§23, ADR-053). Activity counters are sent at start-up, when the
/// keyboard is turned on or off, and when the phone changes user or installation. Events are kept only for an adult who said yes, and sent in batches:
/// every 20 events and when the app leaves the screen.
class Statistics {
  Statistics(this._ref);

  final Ref _ref;
  final _waiting = <Map<String, Object?>>[];
  bool _sending = false;

  static const _batch = 20;
  static const _kept = 50;

  StatisticsApi get _api => _ref.read(statisticsApiProvider);
  String get _version => _ref.read(platformInfoProvider).version;

  /// One of the events the app sends: `app_opened`, `theme_viewed`, `theme_applied`,
  /// `paywall_viewed`, `purchase_started`; [properties] never hold anything typed.
  void record(String name, [Map<String, Object?> properties = const {}]) {
    final privacy = _ref.read(privacyProvider);
    if (!privacy.canConsent || !privacy.statistics) return;
    _waiting.add({
      'name': name,
      'properties': properties,
      'occurredAt': DateTime.now().toUtc().toIso8601String(),
    });
    if (_waiting.length >= _batch) unawaited(flush());
  }

  /// Sends the waiting events. Offline they wait (the newest [_kept]); a batch the server
  /// refuses is not sent again.
  Future<void> flush() async {
    if (_waiting.isEmpty || _sending) return;
    final batch = [..._waiting];
    _waiting.clear();
    _sending = true;
    try {
      await _api.recordEvents(_ref.read(installationProvider), _version, batch);
    } on Object catch (error) {
      if (isOffline(error)) {
        _waiting.insertAll(0, batch);
        if (_waiting.length > _kept) _waiting.removeRange(0, _waiting.length - _kept);
      }
    } finally {
      _sending = false;
    }
  }

  /// The user said no, or is a minor: nothing waiting leaves the phone.
  void discard() => _waiting.clear();

  Future<void> reportActivity({required bool keyboardEnabled}) async {
    final language = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    try {
      await _api.recordActivity(
        installation: _ref.read(installationProvider),
        appVersion: _version,
        osVersion: _ref.read(platformInfoProvider).osVersion,
        language: const {'fr', 'it'}.contains(language) ? language : 'en',
        keyboardEnabled: keyboardEnabled,
      );
    } on Object catch (_) {
      // Counters only: a failure waits for the next start.
    }
  }
}

/// Kept alive by the app's shell from the start.
final statisticsProvider = Provider<Statistics>((ref) {
  final statistics = Statistics(ref);
  final lifecycle = AppLifecycleListener(onHide: statistics.flush);
  void declare() {
    final enabled = ref.read(keyboardStatusProvider).value?.enabled;
    if (enabled != null) unawaited(statistics.reportActivity(keyboardEnabled: enabled));
  }

  ref
    ..onDispose(lifecycle.dispose)
    ..listen(privacyProvider, (_, privacy) {
      if (!privacy.canConsent || !privacy.statistics) statistics.discard();
    })
    // Once the keyboard's state is known at start-up, then each time it is turned on or off.
    ..listen(
      keyboardStatusProvider.select((status) => status.value?.enabled),
      (_, _) => declare(),
      fireImmediately: true,
    )
    // A sign-in, sign-out or deletion: the server takes statistics only from an installation
    // the user declared.
    ..listen(installationProvider, (_, _) => declare())
    ..listen(accountProvider, (_, _) => declare());
  statistics.record('app_opened');
  return statistics;
});
