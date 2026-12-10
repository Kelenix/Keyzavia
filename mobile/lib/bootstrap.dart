import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/platform/keyboard_bridge.dart';
import 'core/storage/preferences.dart';
import 'features/about/licenses.dart';

/// Loads what every screen reads synchronously, while Android still shows the splash screen.
/// [overrides]: the `dev` flavor's simulations (ADR-008).
Future<void> bootstrap(AppConfig config, {List<Override> overrides = const []}) async {
  WidgetsFlutterBinding.ensureInitialized();
  const bridge = KeyboardBridge();
  final (preferences, platform, _) = await (
    SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions()),
    bridge.info(),
    // Android 15 and later draw every app edge to edge; Android 10 to 14 do it on request
    // (ADR-058).
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge),
  ).wait;
  registerLicenses(bridge);
  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        preferencesProvider.overrideWithValue(preferences),
        platformInfoProvider.overrideWithValue(platform),
        ...overrides,
      ],
      child: const KeyzaviaApp(),
    ),
  );
}
