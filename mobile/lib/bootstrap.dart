import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/platform/keyboard_bridge.dart';
import 'core/storage/preferences.dart';
import 'features/about/licenses.dart';

/// Loads what every screen reads synchronously, while Android still shows the splash screen.
Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();
  const bridge = KeyboardBridge();
  final (preferences, platform) = await (
    SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions()),
    bridge.info(),
  ).wait;
  registerLicenses(bridge);
  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        preferencesProvider.overrideWithValue(preferences),
        platformInfoProvider.overrideWithValue(platform),
      ],
      child: const KeyzaviaApp(),
    ),
  );
}
