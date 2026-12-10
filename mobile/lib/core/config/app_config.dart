import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/ads/domain/ads.dart';

enum AppEnvironment { dev, prod }

/// Build-time configuration. Each entry point (`main.dart` for dev, `main_prod.dart` for prod)
/// provides its own instance, so development-only code is never compiled into production.
class AppConfig {
  const AppConfig({
    required this.environment,
    this.serverUrl = '',
    this.serverKey = '',
    this.webUrl = '',
    this.adUnits,
  });

  final AppEnvironment environment;

  /// Keyzavia server and its public key, given with `--dart-define-from-file=env/<flavor>.json`.
  /// The public key is meant to ship in apps: every access is checked by the server (RLS).
  final String serverUrl;
  final String serverKey;

  /// The Keyzavia website: privacy policy and account deletion page (ADR-051).
  final String webUrl;

  /// AdMob ad units: Google's test units in `dev` (§13), ours in production; null shows no ads.
  final AdUnits? adUnits;

  bool get isDev => environment == AppEnvironment.dev;

  /// False in a build made without a server (CI): the catalog then says it is unavailable.
  bool get hasServer => serverUrl.isNotEmpty && serverKey.isNotEmpty;
}

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError('appConfigProvider must be overridden in bootstrap()'),
);
