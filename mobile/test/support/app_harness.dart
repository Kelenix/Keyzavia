import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/app/app.dart';
import 'package:keyzavia/core/backend/backend.dart';
import 'package:keyzavia/core/config/app_config.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/core/storage/preferences.dart';
import 'package:keyzavia/features/catalog/application/catalog_providers.dart';
import 'package:keyzavia/features/catalog/data/catalog_repository.dart';
import 'package:keyzavia/features/catalog/domain/catalog.dart';
import 'package:keyzavia/features/keyboard/application/keyboard_providers.dart';
import 'package:keyzavia/features/keyboard/data/keyboard_files.dart';
import 'package:keyzavia/features/keyboard/domain/keyboard_settings.dart';
import 'package:keyzavia/features/onboarding/application/onboarding_provider.dart';
import 'package:keyzavia/features/themes/application/theme_providers.dart';
import 'package:keyzavia/features/themes/data/theme_downloader.dart';
import 'package:keyzavia/features/themes/domain/downloaded_theme.dart';
import 'package:keyzavia/features/themes/domain/starter_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'catalog_fixture.dart';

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
  Future<int> freeSpace() async => 1 << 30;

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
  Future<void> applyDownloaded(DownloadedTheme theme) async => applied = theme.slug;

  @override
  Future<void> resetTheme() async => applied = null;
}

/// The server: [server] is what it returns, null when the phone is offline.
class FakeCatalogRepository extends CatalogRepository {
  FakeCatalogRepository() : super(backend: null, cacheFile: File('unused'));

  Catalog? saved;
  Catalog? server = testCatalog();
  int fetches = 0;

  @override
  Future<Catalog?> cached() async => saved;

  @override
  Future<Catalog> fetch() async {
    fetches++;
    return server ?? (throw const SocketException('offline'));
  }
}

/// Pictures never arrive in widget tests: tiles show their placeholder.
class FakeCatalogImages extends CatalogImages {
  FakeCatalogImages() : super(backend: null, directory: Directory('unused'));

  @override
  Future<File> file(String path) => Future.error(const ServerUnavailable());
}

/// Downloads succeed at once unless [failure] is set.
class FakeThemeDownloader extends ThemeDownloader {
  FakeThemeDownloader()
    : super(
        backend: null,
        root: Directory('unused'),
        images: FakeCatalogImages(),
        freeSpace: () async => 0,
      );

  final themes = <DownloadedTheme>[];
  DownloadFailure? failure;

  @override
  Future<List<DownloadedTheme>> installed() async => [...themes];

  @override
  Future<DownloadedTheme> download(
    CatalogTheme theme, {
    required void Function(double progress) onProgress,
  }) async {
    onProgress(0.5);
    if (failure case final failure?) throw failure;
    final downloaded = DownloadedTheme(
      id: theme.id,
      slug: theme.slug,
      name: theme.name,
      version: theme.version,
      files: const ['theme.json'],
      sizeBytes: 150 * 1024,
      directory: Directory('unused/${theme.slug}'),
    );
    themes.add(downloaded);
    return downloaded;
  }

  @override
  Future<void> delete(DownloadedTheme theme) async => themes.remove(theme);
}

class AppHarness {
  final bridge = FakeKeyboardBridge();
  final files = FakeKeyboardFiles();
  final catalog = FakeCatalogRepository();
  final downloader = FakeThemeDownloader();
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
        const PlatformInfo(
          keyboardDirectory: 'unused',
          filesDirectory: 'unused',
          cacheDirectory: 'unused',
          version: '1.0.0-dev',
          hasVibrator: true,
        ),
      ),
      keyboardBridgeProvider.overrideWithValue(bridge),
      keyboardFilesProvider.overrideWithValue(files),
      catalogRepositoryProvider.overrideWithValue(catalog),
      catalogImagesProvider.overrideWithValue(FakeCatalogImages()),
      themeDownloaderProvider.overrideWithValue(downloader),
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
