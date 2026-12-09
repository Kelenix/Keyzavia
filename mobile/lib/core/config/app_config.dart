import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppEnvironment { dev, prod }

/// Build-time configuration. Each entry point (`main.dart` for dev, `main_prod.dart` for prod)
/// provides its own instance, so development-only code is never compiled into production.
class AppConfig {
  const AppConfig({required this.environment});

  final AppEnvironment environment;

  bool get isDev => environment == AppEnvironment.dev;
}

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError('appConfigProvider must be overridden in bootstrap()'),
);
