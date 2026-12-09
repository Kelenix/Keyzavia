import 'bootstrap.dart';
import 'core/config/app_config.dart';

/// Development entry point (flavor `dev`, local Docker backend, simulated services).
void main() => bootstrap(const AppConfig(environment: AppEnvironment.dev));
