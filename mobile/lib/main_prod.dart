import 'bootstrap.dart';
import 'core/config/app_config.dart';

/// Production entry point (flavor `prod`). Never imports development-only code.
void main() => bootstrap(const AppConfig(environment: AppEnvironment.prod));
