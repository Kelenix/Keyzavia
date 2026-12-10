import 'bootstrap.dart';
import 'core/config/app_config.dart';
import 'dev/dev_simulations.dart';
import 'features/ads/domain/ads.dart';

/// Development entry point (flavor `dev`, local Docker backend, simulated services).
/// Run with `--dart-define-from-file=env/dev.json` (written by `npm run env`).
void main() => bootstrap(
  const AppConfig(
    environment: AppEnvironment.dev,
    serverUrl: String.fromEnvironment('SUPABASE_URL'),
    serverKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
    webUrl: String.fromEnvironment('WEB_URL'),
    adUnits: AdUnits.googleTest,
  ),
  overrides: devSimulations,
);
