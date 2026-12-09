import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/app/app.dart';
import 'package:keyzavia/core/config/app_config.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/core/storage/preferences.dart';
import 'package:keyzavia/features/keyboard/application/keyboard_providers.dart';
import 'package:keyzavia/features/keyboard/data/keyboard_files.dart';
import 'package:keyzavia/features/keyboard/domain/keyboard_settings.dart';
import 'package:keyzavia/features/onboarding/application/onboarding_provider.dart';
import 'package:keyzavia/features/themes/application/theme_providers.dart';
import 'package:keyzavia/features/themes/domain/starter_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Android's answers, controlled by the test.
class FakeKeyboardBridge implements KeyboardBridge {
  KeyboardStatus current = const KeyboardStatus(enabled: false, selected: false);
  int settingsOpened = 0;
  int pickerShown = 0;
  int forgotten = 0;

  @override
  Future<KeyboardStatus> status() async => current;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<void> showPicker() async => pickerShown++;

  @override
  Future<PlatformInfo> info() => throw UnimplementedError('provided by the harness');

  @override
  Future<bool> forgetLearnedWords() async {
    forgotten++;
    return true;
  }

  @override
  Future<String> dictionaryLicense() async => 'NOTICE';
}

/// The shared folder in memory: widget tests cannot wait for real file operations.
class FakeKeyboardFiles extends KeyboardFiles {
  FakeKeyboardFiles() : super(Directory('unused'));

  KeyboardSettings? saved;
  String? applied;

  @override
  Future<KeyboardSettings> readSettings(String deviceLanguage) async =>
      saved ?? KeyboardSettings.defaults(deviceLanguage);

  @override
  Future<void> writeSettings(KeyboardSettings settings) async => saved = settings;

  @override
  Future<void> applyStarter(StarterTheme theme) async => applied = theme.slug;

  @override
  Future<void> resetTheme() async => applied = null;
}

class AppHarness {
  final bridge = FakeKeyboardBridge();
  final files = FakeKeyboardFiles();
  late final SharedPreferencesWithCache preferences;

  Future<void> init({bool onboardingDone = false}) async {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    preferences = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    if (onboardingDone) await preferences.setBool(OnboardingDoneNotifier.key, true);
  }

  Widget app() => ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(const AppConfig(environment: AppEnvironment.dev)),
      preferencesProvider.overrideWithValue(preferences),
      platformInfoProvider.overrideWithValue(
        const PlatformInfo(keyboardDirectory: 'unused', version: '1.0.0-dev', hasVibrator: true),
      ),
      keyboardBridgeProvider.overrideWithValue(bridge),
      keyboardFilesProvider.overrideWithValue(files),
      // The real list, read here: assets loaded inside a widget test may never arrive.
      starterThemesProvider.overrideWithValue(
        AsyncData(
          StarterTheme.parseAll(
            File('${StarterTheme.folder}/starter-themes.json').readAsStringSync(),
          ),
        ),
      ),
    ],
    child: const KeyzaviaApp(),
  );
}

/// Scrolls the screen's list until [finder] is built and visible, so that a tap lands on it.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
}
