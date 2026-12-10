import 'bootstrap.dart';
import 'core/config/app_config.dart';
import 'features/ads/domain/ads.dart';

/// Production entry point (flavor `prod`). Never imports development-only code.
void main() => bootstrap(
  AppConfig(
    environment: AppEnvironment.prod,
    serverUrl: const String.fromEnvironment('SUPABASE_URL'),
    serverKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
    webUrl: const String.fromEnvironment('WEB_URL', defaultValue: 'https://keyzavia.kelenix.com'),
    adUnits: AdUnits.fromEnvironment(),
  ),
);
